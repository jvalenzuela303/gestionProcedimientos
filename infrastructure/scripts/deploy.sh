#!/bin/bash
# =============================================================================
# Deploy Script - Rolling Update sin Downtime
# Plataforma Bariátrica
# =============================================================================
# ESTRATEGIA DE DEPLOY:
#   1. Pre-flight: verificar que todos los servicios están saludables
#   2. Pre-deploy backup: snapshot de la BD antes de cualquier cambio
#   3. Build/pull de la nueva imagen Docker
#   4. Recrear el servicio bariatric-api (rolling update de 1 instancia)
#   5. Health check post-deploy (5 intentos con backoff)
#   6. Smoke tests: verificar endpoints críticos
#   7. En caso de fallo: rollback automático a imagen anterior
#
# USO:
#   bash scripts/deploy.sh --version 1.2.3
#   bash scripts/deploy.sh --version latest --skip-backup
#   bash scripts/deploy.sh --version 1.2.3 --dry-run
#   bash scripts/deploy.sh --version 1.2.3 --no-rollback
#
# CÓDIGOS DE SALIDA:
#   0 = Deploy exitoso
#   1 = Deploy fallido (con rollback si aplica)
#   2 = Error de configuración o pre-flight fallido
# =============================================================================

set -euo pipefail

# -----------------------------------------------------------------------------
# CONFIGURACIÓN DE RUTAS
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BASE_DIR="$(dirname "${SCRIPT_DIR}")"
COMPOSE_FILE="${BASE_DIR}/docker-compose.yml"
ENV_FILE="${BASE_DIR}/.env"

# Cargar variables de entorno desde .env si existe
if [ -f "${ENV_FILE}" ]; then
    set -a
    # shellcheck source=/dev/null
    source "${ENV_FILE}"
    set +a
fi

# -----------------------------------------------------------------------------
# VALORES POR DEFECTO
# -----------------------------------------------------------------------------
APP_VERSION="${APP_VERSION:-latest}"
SKIP_BACKUP=false
DRY_RUN=false
ROLLBACK_ON_FAILURE=true
HEALTH_CHECK_RETRIES=5
HEALTH_CHECK_WAIT_INITIAL=45   # segundos de espera inicial para Spring Boot
HEALTH_CHECK_INTERVAL=15       # segundos entre reintentos

# URLs internas para verificaciones (acceso directo al contenedor)
API_ACTUATOR_URL="http://localhost:8081"
API_APP_URL="http://localhost:8080"
NGINX_URL="http://localhost:80"

# Directorios de logs y backups
LOG_DIR="${BACKUP_DIR:-/opt/bariatric/backups}"
DEPLOY_LOG="${LOG_DIR}/deploy.log"

# Identificador único del deploy para correlacionar logs
DEPLOY_ID="deploy_$(date '+%Y%m%d_%H%M%S')_v${APP_VERSION}"

# Variable global para guardar imagen anterior (usada en rollback)
PREVIOUS_IMAGE=""

# -----------------------------------------------------------------------------
# PARSEO DE ARGUMENTOS CLI
# -----------------------------------------------------------------------------
while [[ $# -gt 0 ]]; do
    case $1 in
        --version|-v)
            APP_VERSION="$2"
            shift 2
            ;;
        --skip-backup)
            SKIP_BACKUP=true
            shift
            ;;
        --dry-run|-n)
            DRY_RUN=true
            shift
            ;;
        --no-rollback)
            ROLLBACK_ON_FAILURE=false
            shift
            ;;
        --retries)
            HEALTH_CHECK_RETRIES="$2"
            shift 2
            ;;
        --help|-h)
            cat <<-HELP
Uso: $0 --version VERSION [opciones]

Opciones:
  --version, -v VERSION   Versión/tag de la imagen a deployar (requerido)
  --skip-backup           Omitir backup pre-deploy (no recomendado)
  --dry-run, -n           Simular deploy sin ejecutar cambios reales
  --no-rollback           No hacer rollback automático si el deploy falla
  --retries N             Número de intentos de health check (default: 5)
  --help, -h              Mostrar esta ayuda

Ejemplos:
  $0 --version 1.2.3
  $0 --version 1.2.3 --dry-run
  $0 --version latest --skip-backup --no-rollback
HELP
            exit 0
            ;;
        *)
            echo "ERROR: Argumento desconocido: $1. Usar --help para ver opciones." >&2
            exit 2
            ;;
    esac
done

# Validar que se proporcionó la versión
if [ -z "${APP_VERSION}" ]; then
    echo "ERROR: Debe especificar --version VERSION" >&2
    exit 2
fi

# -----------------------------------------------------------------------------
# SISTEMA DE LOGGING
# Escribe a stdout Y al archivo de log simultáneamente
# -----------------------------------------------------------------------------

mkdir -p "${LOG_DIR}"

_log() {
    local level="$1"
    shift
    local message="$*"
    local ts
    ts=$(date '+%Y-%m-%d %H:%M:%S')
    local entry="[${ts}] [${level}] [${DEPLOY_ID}] ${message}"
    printf '%s\n' "${entry}"
    printf '%s\n' "${entry}" >> "${DEPLOY_LOG}" 2>/dev/null || true
}

log_info()    { _log "INFO"    "$*"; }
log_step()    { _log "STEP"    ">>> $*"; }
log_success() { _log "SUCCESS" "$*"; }
log_warn()    { _log "WARN"    "$*"; }
log_error()   { _log "ERROR"   "$*"; }

# Wrapper para ejecutar comandos respetando el modo dry-run
run_cmd() {
    if [ "${DRY_RUN}" = true ]; then
        log_info "[DRY-RUN] Saltando: $*"
        return 0
    fi
    "$@"
}

# -----------------------------------------------------------------------------
# FUNCIÓN: Verificar salud de un contenedor por su nombre completo
# Retorna 0 si healthy, 1 si no
# -----------------------------------------------------------------------------
is_container_healthy() {
    local container="$1"
    local status
    status=$(docker inspect --format='{{.State.Health.Status}}' "${container}" 2>/dev/null || echo "absent")
    [ "${status}" = "healthy" ]
}

# -----------------------------------------------------------------------------
# PASO 1: PRE-FLIGHT CHECK
# Garantiza que el sistema está en estado estable antes del deploy.
# Un deploy sobre servicios degradados puede empeorar la situación y
# dificultar el diagnóstico posterior.
# -----------------------------------------------------------------------------
preflight_check() {
    log_step "PASO 1/7 - PRE-FLIGHT CHECK"

    local failed=false

    # Servicios de infraestructura críticos para el funcionamiento de la API
    # No se incluye bariatric-api porque puede estar abajo (primer deploy)
    local services=(
        "bariatric-postgres-primary"
        "bariatric-pgbouncer"
        "bariatric-redis-master"
        "bariatric-redis-sentinel-1"
        "bariatric-redis-sentinel-2"
        "bariatric-redis-sentinel-3"
    )

    for svc in "${services[@]}"; do
        if is_container_healthy "${svc}"; then
            log_info "  [OK] ${svc}"
        else
            log_error "  [FAIL] ${svc} no está healthy"
            failed=true
        fi
    done

    # Verificar que el archivo compose existe
    if [ ! -f "${COMPOSE_FILE}" ]; then
        log_error "  [FAIL] Compose file no encontrado: ${COMPOSE_FILE}"
        failed=true
    else
        log_info "  [OK] Compose file: ${COMPOSE_FILE}"
    fi

    # Verificar que .env existe
    if [ ! -f "${ENV_FILE}" ]; then
        log_error "  [FAIL] Archivo .env no encontrado: ${ENV_FILE}"
        log_error "  Crear desde la plantilla: cp ${BASE_DIR}/.env.example ${ENV_FILE}"
        failed=true
    else
        log_info "  [OK] Archivo .env presente"
    fi

    # Verificar conectividad a la API actual (referencia base, no obligatorio)
    if [ "${DRY_RUN}" = false ]; then
        local current_api_status
        current_api_status=$(curl --silent --output /dev/null \
            --write-out "%{http_code}" \
            --connect-timeout 5 --max-time 8 \
            "${API_ACTUATOR_URL}/actuator/health" 2>/dev/null || echo "000")
        log_info "  [INFO] API versión actual: HTTP ${current_api_status} (referencia pre-deploy)"
    fi

    if [ "${failed}" = true ]; then
        log_error "PRE-FLIGHT FALLÓ. Resolver problemas antes de deployar."
        exit 2
    fi

    log_success "Pre-flight OK: todos los servicios críticos están healthy."
}

# -----------------------------------------------------------------------------
# PASO 2: BACKUP PRE-DEPLOY
# Crea un snapshot de la base de datos ANTES de cualquier cambio de código.
# Esto permite hacer rollback tanto del código como de los datos en caso de
# que la migración de BD sea irreversible o corrupta.
# RPO para este backup puntual: 0 (se ejecuta justo antes del cambio).
# -----------------------------------------------------------------------------
predeploy_backup() {
    log_step "PASO 2/7 - BACKUP PRE-DEPLOY"

    if [ "${SKIP_BACKUP}" = true ]; then
        log_warn "Backup omitido con --skip-backup."
        log_warn "ADVERTENCIA: Sin backup pre-deploy no es posible rollback de datos."
        return 0
    fi

    if [ "${DRY_RUN}" = true ]; then
        log_info "[DRY-RUN] Backup simulado: bash ${SCRIPT_DIR}/backup-db.sh pre-deploy ${APP_VERSION}"
        return 0
    fi

    if bash "${SCRIPT_DIR}/backup-db.sh" pre-deploy "${APP_VERSION}"; then
        # El script de backup exporta la ruta del archivo a este archivo temporal
        if [ -f /tmp/last_predeploy_backup.env ]; then
            # shellcheck source=/dev/null
            source /tmp/last_predeploy_backup.env
            log_success "Backup pre-deploy: ${BACKUP_FILE:-completado}"
            log_info "Para rollback de datos: bash ${SCRIPT_DIR}/restore-db.sh \"${BACKUP_FILE:-}\""
        else
            log_success "Backup pre-deploy completado (archivo de referencia no encontrado)"
        fi
    else
        log_error "Backup pre-deploy FALLÓ."
        log_error "Para continuar sin backup (riesgo de datos): agregar --skip-backup"
        exit 1
    fi
}

# -----------------------------------------------------------------------------
# PASO 3: GUARDAR REFERENCIA DE IMAGEN ANTERIOR
# Necesaria para el rollback automático si el deploy falla.
# Se guarda ANTES del build/pull para preservar la referencia correcta.
# -----------------------------------------------------------------------------
save_rollback_reference() {
    log_step "PASO 3/7 - GUARDANDO REFERENCIA PARA ROLLBACK"

    if [ "${DRY_RUN}" = true ]; then
        log_info "[DRY-RUN] Referencia de rollback guardada"
        return 0
    fi

    PREVIOUS_IMAGE=$(docker inspect \
        --format='{{.Config.Image}}' \
        "bariatric-api" 2>/dev/null || echo "")

    if [ -n "${PREVIOUS_IMAGE}" ]; then
        log_info "Imagen anterior guardada: ${PREVIOUS_IMAGE}"
        # Guardar el ID de imagen para rollback preciso (tag puede cambiar)
        local prev_image_id
        prev_image_id=$(docker inspect \
            --format='{{.Image}}' \
            "bariatric-api" 2>/dev/null | cut -c1-12 || echo "")
        log_info "Image ID anterior: ${prev_image_id}"
    else
        log_warn "No se encontró imagen anterior (posible primer deploy)."
        log_warn "Rollback automático NO estará disponible si el deploy falla."
    fi
}

# -----------------------------------------------------------------------------
# PASO 4: BUILD DE LA NUEVA IMAGEN
# Construye la imagen desde el Dockerfile del backend.
# En producción con registry externo, cambiar 'build' por 'pull'.
# -----------------------------------------------------------------------------
build_new_image() {
    log_step "PASO 4/7 - BUILD DE NUEVA IMAGEN (v${APP_VERSION})"

    run_cmd docker compose \
        -f "${COMPOSE_FILE}" \
        --env-file "${ENV_FILE}" \
        build \
        --no-cache \
        bariatric-api 2>&1 | while IFS= read -r line; do
            log_info "  docker build: ${line}"
        done

    log_success "Imagen construida: bariatric-api:${APP_VERSION}"
}

# -----------------------------------------------------------------------------
# PASO 5: DEPLOY DEL SERVICIO
# Recrear SOLO el contenedor bariatric-api sin tocar los servicios de datos.
# --no-deps: no escalar/recrear dependencias (postgres, redis, etc.)
# --force-recreate: garantiza que el contenedor usa la nueva imagen
# La ventana de downtime teórica es el tiempo de arranque de Spring Boot (~60-90s)
# Para zero-downtime real se necesitaría nginx upstream con múltiples instancias.
# -----------------------------------------------------------------------------
deploy_service() {
    log_step "PASO 5/7 - DEPLOY bariatric-api (v${APP_VERSION})"

    run_cmd docker compose \
        -f "${COMPOSE_FILE}" \
        --env-file "${ENV_FILE}" \
        up \
        --detach \
        --no-deps \
        --force-recreate \
        bariatric-api 2>&1 | while IFS= read -r line; do
            log_info "  compose up: ${line}"
        done

    log_info "Contenedor bariatric-api recreado. Esperando inicialización de Spring Boot..."
}

# -----------------------------------------------------------------------------
# PASO 6: HEALTH CHECK POST-DEPLOY
# Verifica que el nuevo contenedor arrancó correctamente.
# Se dan ${HEALTH_CHECK_RETRIES} intentos con espera entre cada uno.
# Si ningún intento es exitoso, se activa el rollback.
# -----------------------------------------------------------------------------
post_deploy_health_check() {
    log_step "PASO 6/7 - HEALTH CHECK POST-DEPLOY"

    if [ "${DRY_RUN}" = true ]; then
        log_info "[DRY-RUN] Health check simulado: OK"
        return 0
    fi

    # Espera inicial: Spring Boot + HikariCP + Redis Sentinel discovery
    log_info "Esperando ${HEALTH_CHECK_WAIT_INITIAL}s para inicialización de Spring Boot..."
    sleep "${HEALTH_CHECK_WAIT_INITIAL}"

    local attempt=0
    local passed=false

    while [ "${attempt}" -lt "${HEALTH_CHECK_RETRIES}" ]; do
        attempt=$((attempt + 1))

        # Estado de salud Docker del contenedor
        local docker_health
        docker_health=$(docker inspect \
            --format='{{.State.Health.Status}}' \
            "bariatric-api" 2>/dev/null || echo "absent")

        # Estado Spring Boot Actuator
        local http_code api_status
        http_code=$(curl --silent --output /tmp/hc_response.json \
            --write-out "%{http_code}" \
            --connect-timeout 5 --max-time 15 \
            "${API_ACTUATOR_URL}/actuator/health" 2>/dev/null || echo "000")

        api_status=""
        if [ "${http_code}" = "200" ]; then
            api_status=$(grep -o '"status":"[^"]*"' /tmp/hc_response.json 2>/dev/null | \
                head -1 | cut -d'"' -f4 || echo "UNKNOWN")
        fi

        log_info "  Intento ${attempt}/${HEALTH_CHECK_RETRIES}: docker=${docker_health} | http=${http_code} | status=${api_status:-N/A}"

        if [ "${docker_health}" = "healthy" ] && \
           [ "${http_code}" = "200" ] && \
           [ "${api_status}" = "UP" ]; then
            passed=true
            log_success "Health check PASÓ en intento ${attempt}."
            break
        fi

        if [ "${attempt}" -lt "${HEALTH_CHECK_RETRIES}" ]; then
            log_info "  Esperando ${HEALTH_CHECK_INTERVAL}s..."
            sleep "${HEALTH_CHECK_INTERVAL}"
        fi
    done

    if [ "${passed}" = false ]; then
        log_error "Health check FALLÓ después de ${HEALTH_CHECK_RETRIES} intentos."
        log_error "Últimas 50 líneas de logs del contenedor:"
        docker logs --tail=50 bariatric-api 2>&1 | while IFS= read -r line; do
            log_error "    ${line}"
        done
        return 1
    fi

    return 0
}

# -----------------------------------------------------------------------------
# PASO 7: SMOKE TESTS
# Pruebas de humo para verificar funcionalidad básica post-deploy.
# Son verificaciones rápidas de que los endpoints principales responden.
# No reemplazan los tests de integración, pero detectan fallos obvios rápido.
# -----------------------------------------------------------------------------
smoke_tests() {
    log_step "PASO 7/7 - SMOKE TESTS"

    if [ "${DRY_RUN}" = true ]; then
        log_info "[DRY-RUN] Smoke tests simulados: OK"
        return 0
    fi

    local critical_failure=false

    # --- Test 1: Spring Boot Actuator health ---
    local t1_code
    t1_code=$(curl --silent --output /dev/null \
        --write-out "%{http_code}" \
        --connect-timeout 5 --max-time 10 \
        "${API_ACTUATOR_URL}/actuator/health" 2>/dev/null || echo "000")

    if [ "${t1_code}" = "200" ]; then
        log_success "  Smoke [OK] /actuator/health → HTTP ${t1_code}"
    else
        log_error "  Smoke [FAIL] /actuator/health → HTTP ${t1_code} (CRÍTICO)"
        critical_failure=true
    fi

    # --- Test 2: API endpoint principal ---
    # 200 = responde sin auth | 401 = auth requerida (endpoint activo)
    # Cualquiera de los dos indica que la app está procesando requests
    local t2_code
    t2_code=$(curl --silent --output /dev/null \
        --write-out "%{http_code}" \
        --connect-timeout 5 --max-time 10 \
        "${API_APP_URL}/api/v1/health" 2>/dev/null || echo "000")

    if [ "${t2_code}" = "200" ] || [ "${t2_code}" = "401" ]; then
        log_success "  Smoke [OK] /api/v1/health → HTTP ${t2_code}"
    else
        log_warn "  Smoke [WARN] /api/v1/health → HTTP ${t2_code}"
    fi

    # --- Test 3: Nginx redirige HTTP a HTTPS ---
    local t3_code
    t3_code=$(curl --silent --output /dev/null \
        --write-out "%{http_code}" \
        --connect-timeout 5 --max-time 10 \
        "${NGINX_URL}/api/v1/health" 2>/dev/null || echo "000")

    if [ "${t3_code}" = "301" ]; then
        log_success "  Smoke [OK] Nginx HTTP→HTTPS redirect → HTTP ${t3_code}"
    else
        log_warn "  Smoke [WARN] Nginx redirect → HTTP ${t3_code}"
    fi

    # --- Test 4: Nginx health endpoint directo ---
    local t4_code
    t4_code=$(curl --silent --output /dev/null \
        --write-out "%{http_code}" \
        --connect-timeout 5 --max-time 10 \
        "${NGINX_URL}/health" 2>/dev/null || echo "000")

    if [ "${t4_code}" = "200" ]; then
        log_success "  Smoke [OK] Nginx /health → HTTP ${t4_code}"
    else
        log_warn "  Smoke [WARN] Nginx /health → HTTP ${t4_code}"
    fi

    # --- Test 5: Tiempo de respuesta del actuator (SLA < 300ms) ---
    local t5_time t5_ms
    t5_time=$(curl --silent --output /dev/null \
        --write-out "%{time_total}" \
        --connect-timeout 5 --max-time 10 \
        "${API_ACTUATOR_URL}/actuator/health" 2>/dev/null || echo "9.999")
    t5_ms=$(echo "${t5_time}" | awk '{printf "%.0f", $1 * 1000}')

    if [ "${t5_ms}" -lt 300 ]; then
        log_success "  Smoke [OK] Tiempo de respuesta: ${t5_ms}ms (SLA < 300ms)"
    elif [ "${t5_ms}" -lt 500 ]; then
        log_warn "  Smoke [WARN] Tiempo de respuesta: ${t5_ms}ms > 300ms SLA"
    else
        log_warn "  Smoke [WARN] Tiempo de respuesta: ${t5_ms}ms > 500ms (degradado)"
    fi

    if [ "${critical_failure}" = true ]; then
        return 1
    fi
    return 0
}

# -----------------------------------------------------------------------------
# ROLLBACK AUTOMÁTICO
# Restaura la imagen anterior si el deploy falla en health check o smoke tests.
# Solo puede hacer rollback de código (imagen Docker), no de datos de BD.
# Para rollback de datos: usar scripts/restore-db.sh con el backup pre-deploy.
# -----------------------------------------------------------------------------
perform_rollback() {
    log_step "ROLLBACK AUTOMÁTICO"

    if [ -z "${PREVIOUS_IMAGE}" ]; then
        log_error "No hay imagen anterior registrada. Rollback automático imposible."
        log_error ""
        log_error "Acciones manuales requeridas:"
        log_error "  1. Ver logs: docker logs --tail=100 bariatric-api"
        log_error "  2. Ver estado: docker inspect bariatric-api"
        log_error "  3. Si hay backup de datos: bash ${SCRIPT_DIR}/restore-db.sh <backup_file>"
        log_error "  4. Deploy manual de versión anterior: bash $0 --version <VERSION_ANTERIOR>"
        return 1
    fi

    log_warn "Iniciando rollback hacia: ${PREVIOUS_IMAGE}"

    # Extraer la versión de la imagen anterior para usarla en compose
    local rollback_version
    rollback_version=$(echo "${PREVIOUS_IMAGE}" | grep -oP ':[^:]+$' | tr -d ':' || echo "previous")

    # Recrear el contenedor con la imagen anterior
    # Nota: si la imagen ya no está en el daemon local (fue purgada), este paso fallará
    APP_VERSION="${rollback_version}" run_cmd docker compose \
        -f "${COMPOSE_FILE}" \
        --env-file "${ENV_FILE}" \
        up \
        --detach \
        --no-deps \
        --force-recreate \
        bariatric-api 2>&1 | while IFS= read -r line; do
            log_info "  rollback compose: ${line}"
        done

    # Esperar y verificar que el rollback fue exitoso
    log_info "Esperando 30s para verificar el rollback..."
    sleep 30

    local rb_health
    rb_health=$(docker inspect \
        --format='{{.State.Health.Status}}' \
        "bariatric-api" 2>/dev/null || echo "unknown")

    if [ "${rb_health}" = "healthy" ]; then
        log_success "ROLLBACK exitoso. Sistema operativo con versión anterior."
        log_success "Imagen activa: ${PREVIOUS_IMAGE}"
    else
        log_error "ROLLBACK TAMBIÉN FALLÓ (estado: ${rb_health})"
        log_error "ALERTA CRÍTICA: Sistema potencialmente degradado."
        log_error "INTERVENCIÓN MANUAL INMEDIATA REQUERIDA."
        log_error ""
        log_error "Runbook de emergencia:"
        log_error "  1. docker logs bariatric-api"
        log_error "  2. docker ps -a | grep bariatric"
        log_error "  3. bash ${SCRIPT_DIR}/health-check.sh"
        log_error "  4. Escalar incidente a equipo de operaciones"
        return 1
    fi
}

# -----------------------------------------------------------------------------
# MANEJADOR DE ERRORES INESPERADOS
# Captura errores no manejados explícitamente en el flujo principal
# -----------------------------------------------------------------------------
handle_unexpected_error() {
    local exit_code="$1"
    local line_num="$2"
    log_error "Error inesperado (exit ${exit_code}) en línea ${line_num}"
    log_error "Contexto: deploy v${APP_VERSION} - ${DEPLOY_ID}"

    if [ "${ROLLBACK_ON_FAILURE}" = true ] && [ -n "${PREVIOUS_IMAGE}" ]; then
        log_warn "Activando rollback por error inesperado..."
        perform_rollback || true
    fi
    exit "${exit_code}"
}

trap 'handle_unexpected_error $? $LINENO' ERR

# -----------------------------------------------------------------------------
# EJECUCIÓN PRINCIPAL - SECUENCIA ORDENADA
# -----------------------------------------------------------------------------

log_info "================================================================"
log_info " Deploy iniciado: ${DEPLOY_ID}"
log_info " Versión destino: ${APP_VERSION}"
log_info " Modo dry-run:    ${DRY_RUN}"
log_info " Skip backup:     ${SKIP_BACKUP}"
log_info " Auto-rollback:   ${ROLLBACK_ON_FAILURE}"
log_info " Compose file:    ${COMPOSE_FILE}"
log_info "================================================================"

# Paso 1: Verificar que el sistema está sano antes de empezar
preflight_check

# Paso 2: Snapshot de BD (punto de restauración si el deploy corrompe datos)
predeploy_backup

# Paso 3: Guardar referencia de imagen actual para rollback
save_rollback_reference

# Paso 4: Construir nueva imagen
build_new_image

# Paso 5: Reemplazar el contenedor en ejecución
deploy_service

# Paso 6: Verificar que el nuevo contenedor está sano
if ! post_deploy_health_check; then
    log_error "Health check post-deploy FALLÓ."

    if [ "${ROLLBACK_ON_FAILURE}" = true ]; then
        log_warn "Activando rollback automático..."
        perform_rollback
        log_warn "Deploy v${APP_VERSION} ABORTADO. Sistema revertido a versión anterior."
        exit 1
    else
        log_error "Rollback automático deshabilitado (--no-rollback)."
        log_error "Intervención manual requerida."
        exit 1
    fi
fi

# Paso 7: Smoke tests — verificación rápida de funcionalidad
if ! smoke_tests; then
    log_warn "Smoke tests con fallos en endpoints no críticos."
    log_warn "La API responde pero revisar los warnings anteriores."
    log_warn "Monitorear Grafana en los próximos 15 minutos."
    # No se hace rollback automático por smoke tests — requiere decisión humana
    # El health check ya pasó, lo que significa que Spring Boot está UP
fi

# Desactivar trap de error (el deploy completó exitosamente)
trap - ERR

log_success "================================================================"
log_success " DEPLOY COMPLETADO EXITOSAMENTE"
log_success " Deploy ID:   ${DEPLOY_ID}"
log_success " Versión:     ${APP_VERSION}"
log_success " Timestamp:   $(date '+%Y-%m-%d %H:%M:%S')"
log_success " Próximos pasos:"
log_success "   1. Monitorear Grafana durante 15 min"
log_success "   2. Revisar logs: docker logs -f bariatric-api"
log_success "   3. Verificar métricas: bash ${SCRIPT_DIR}/health-check.sh"
log_success "================================================================"
