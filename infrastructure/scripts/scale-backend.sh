#!/usr/bin/env bash
# =============================================================================
# SCALE BACKEND — Plataforma Bariátrica
# Escalar instancias de bariatric-api con validaciones de capacidad
# =============================================================================
# Uso:
#   ./scale-backend.sh <N>        Escalar a N instancias (1-5)
#   ./scale-backend.sh --status   Ver instancias actuales y estado
#
# El escalado horizontal aumenta la capacidad de la API.
# Cada instancia necesita:
#   - ~512MB RAM
#   - Conexiones a PgBouncer (limitadas por max_client_conn)
#   - Conexiones a Redis
#
# Nginx hace load balancing entre las instancias.
# PgBouncer maneja el pool de conexiones a PostgreSQL.
# =============================================================================

set -euo pipefail

# =============================================================================
# CONFIGURACIÓN
# =============================================================================
readonly SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly INFRA_DIR="$(dirname "${SCRIPT_DIR}")"
readonly LOG_DIR="/opt/bariatrica/logs/scale"
readonly LOG_FILE="${LOG_DIR}/scale-$(date '+%Y%m%d-%H%M%S').log"

readonly SERVICE_NAME="bariatric-api"
readonly MIN_INSTANCES=1
readonly MAX_INSTANCES=5

# Recursos por instancia de la API
readonly RAM_PER_INSTANCE_MB=512         # RAM estimada por instancia (con JVM)
readonly DB_CONNECTIONS_PER_INSTANCE=20  # Conexiones HikariCP por instancia (max-pool-size)
readonly REDIS_CONNECTIONS_PER_INSTANCE=10

# Límites del sistema
readonly PGBOUNCER_MAX_CONNECTIONS=200   # max_client_conn en pgbouncer.ini
readonly REDIS_MAX_CONNECTIONS=100       # maxclients en redis.conf

# =============================================================================
# COLORES Y LOGGING
# =============================================================================
readonly RED='\033[0;31m'
readonly GREEN='\033[0;32m'
readonly YELLOW='\033[1;33m'
readonly BLUE='\033[0;34m'
readonly BOLD='\033[1m'
readonly NC='\033[0m'

log()     { echo -e "$(date '+%Y-%m-%d %H:%M:%S') [INFO]  ${BLUE}$*${NC}" | tee -a "${LOG_FILE}"; }
warn()    { echo -e "$(date '+%Y-%m-%d %H:%M:%S') [WARN]  ${YELLOW}$*${NC}" | tee -a "${LOG_FILE}"; }
error()   { echo -e "$(date '+%Y-%m-%d %H:%M:%S') [ERROR] ${RED}$*${NC}" | tee -a "${LOG_FILE}" >&2; }
success() { echo -e "$(date '+%Y-%m-%d %H:%M:%S') [OK]    ${GREEN}$*${NC}" | tee -a "${LOG_FILE}"; }

# =============================================================================
# INICIALIZACIÓN
# =============================================================================
init() {
  mkdir -p "${LOG_DIR}"
  touch "${LOG_FILE}"

  # Cargar variables de entorno
  local env_file="${INFRA_DIR}/.env"
  if [[ -f "${env_file}" ]]; then
    set -a
    # shellcheck disable=SC1090
    source "${env_file}"
    set +a
  fi
}

# =============================================================================
# STATUS — Mostrar estado actual
# =============================================================================
show_status() {
  echo ""
  echo -e "${BOLD}=== ESTADO ACTUAL DE BARIATRIC-API ===${NC}"
  echo ""

  # Número de instancias corriendo
  local running_count
  running_count=$(docker compose -f "${INFRA_DIR}/docker-compose.yml" ps \
    --format json "${SERVICE_NAME}" 2>/dev/null \
    | jq -r '[.[] | select(.State == "running")] | length' 2>/dev/null || echo "0")

  echo -e "Instancias running:    ${BOLD}${running_count}${NC}"
  echo ""

  # Estado de cada instancia
  echo "Detalle por instancia:"
  docker compose -f "${INFRA_DIR}/docker-compose.yml" ps "${SERVICE_NAME}" 2>/dev/null || true
  echo ""

  # Memoria libre del host
  local free_mem_mb
  free_mem_mb=$(awk '/MemAvailable/ {printf "%.0f", $2/1024}' /proc/meminfo)
  echo -e "Memoria libre del host: ${free_mem_mb}MB"

  # Conexiones actuales a PgBouncer
  echo ""
  echo "Conexiones PgBouncer:"
  docker exec pgbouncer \
    psql -U pgbouncer -p 6432 pgbouncer -c "SHOW POOLS;" 2>/dev/null || \
    echo "  (PgBouncer no disponible)"

  echo ""
  echo "Máximo instancias soportadas:"
  local max_by_ram=$(( free_mem_mb / RAM_PER_INSTANCE_MB ))
  local max_by_pgb=$(( PGBOUNCER_MAX_CONNECTIONS / DB_CONNECTIONS_PER_INSTANCE ))
  local max_by_redis=$(( REDIS_MAX_CONNECTIONS / REDIS_CONNECTIONS_PER_INSTANCE ))
  echo "  Por RAM disponible:        ${max_by_ram} instancias adicionales"
  echo "  Por conexiones PgBouncer:  ${max_by_pgb} instancias totales"
  echo "  Por conexiones Redis:      ${max_by_redis} instancias totales"
}

# =============================================================================
# VALIDACIONES DE CAPACIDAD
# =============================================================================
validate_capacity() {
  local target_instances="$1"
  local current_instances="$2"

  log "Validando capacidad del sistema para ${target_instances} instancias..."

  local validation_failed=0

  # 1. Verificar memoria disponible
  local free_mem_mb
  free_mem_mb=$(awk '/MemAvailable/ {printf "%.0f", $2/1024}' /proc/meminfo)
  local new_instances=$(( target_instances - current_instances ))
  local required_mem=$(( new_instances * RAM_PER_INSTANCE_MB ))

  if [[ ${new_instances} -gt 0 && ${required_mem} -gt ${free_mem_mb} ]]; then
    error "Memoria insuficiente: necesita ~${required_mem}MB para ${new_instances} nuevas instancias, disponible: ${free_mem_mb}MB"
    ((validation_failed++))
  else
    success "Memoria suficiente: ~${free_mem_mb}MB libre, necesario: ~${required_mem}MB"
  fi

  # 2. Verificar conexiones disponibles en PgBouncer
  local required_db_connections=$(( target_instances * DB_CONNECTIONS_PER_INSTANCE ))
  if [[ ${required_db_connections} -gt ${PGBOUNCER_MAX_CONNECTIONS} ]]; then
    error "Conexiones DB insuficientes: ${required_db_connections} requeridas vs ${PGBOUNCER_MAX_CONNECTIONS} máximo en PgBouncer"
    error "Ajustar max_client_conn en pgbouncer.ini antes de escalar"
    ((validation_failed++))
  else
    success "Conexiones DB suficientes: ${required_db_connections}/${PGBOUNCER_MAX_CONNECTIONS} requeridas"
  fi

  # 3. Verificar conexiones Redis
  local required_redis_connections=$(( target_instances * REDIS_CONNECTIONS_PER_INSTANCE ))
  if [[ ${required_redis_connections} -gt ${REDIS_MAX_CONNECTIONS} ]]; then
    warn "Conexiones Redis podrían ser insuficientes: ${required_redis_connections} vs ${REDIS_MAX_CONNECTIONS} máximo"
    warn "Considerar aumentar maxclients en redis.conf"
    # Warning solo, no fail — Redis acepta algunas conexiones sobre el límite
  else
    success "Conexiones Redis suficientes: ${required_redis_connections}/${REDIS_MAX_CONNECTIONS}"
  fi

  # 4. Verificar que PgBouncer está disponible
  if ! docker exec pgbouncer psql -U pgbouncer -p 6432 pgbouncer -c "SHOW VERSION;" &>/dev/null; then
    error "PgBouncer no está disponible — el escalado podría no distribuir conexiones correctamente"
    ((validation_failed++))
  else
    success "PgBouncer disponible y respondiendo"
  fi

  # 5. Verificar espacio en disco para logs
  local disk_avail_mb
  disk_avail_mb=$(df -BM /opt/bariatrica 2>/dev/null | awk 'NR==2 {gsub("M",""); print $4}' || echo "999999")
  if [[ ${disk_avail_mb} -lt 500 ]]; then
    warn "Espacio en disco bajo: ${disk_avail_mb}MB disponible en /opt/bariatrica"
  fi

  if [[ ${validation_failed} -gt 0 ]]; then
    error "Validaciones de capacidad fallaron (${validation_failed} errores)"
    return 1
  fi

  success "Todas las validaciones de capacidad pasaron"
  return 0
}

# =============================================================================
# ESCALAR
# =============================================================================
scale() {
  local target_instances="$1"

  # Obtener instancias actuales
  local current_instances
  current_instances=$(docker compose -f "${INFRA_DIR}/docker-compose.yml" ps \
    --format json "${SERVICE_NAME}" 2>/dev/null \
    | jq -r 'length' 2>/dev/null || echo "1")

  log "Instancias actuales: ${current_instances} → objetivo: ${target_instances}"

  if [[ ${current_instances} -eq ${target_instances} ]]; then
    log "Ya hay ${target_instances} instancias corriendo. Sin cambios."
    return 0
  fi

  # Validar capacidad
  if ! validate_capacity "${target_instances}" "${current_instances}"; then
    error "Escalado abortado por validaciones de capacidad"
    exit 1
  fi

  # Ejecutar escalado
  log "Escalando ${SERVICE_NAME} a ${target_instances} instancias..."
  if docker compose -f "${INFRA_DIR}/docker-compose.yml" \
      up --scale "${SERVICE_NAME}=${target_instances}" \
      --no-deps -d \
      "${SERVICE_NAME}" 2>&1 | tee -a "${LOG_FILE}"; then
    log "Comando de escalado ejecutado. Verificando instancias..."
  else
    error "El comando de escalado falló"
    exit 1
  fi

  # Esperar a que las nuevas instancias sean healthy
  log "Esperando que las nuevas instancias sean healthy (máx 120s)..."
  local elapsed=0
  local healthy_count=0
  local max_wait=120

  while [[ ${elapsed} -lt ${max_wait} ]]; do
    healthy_count=$(docker compose -f "${INFRA_DIR}/docker-compose.yml" ps \
      --format json "${SERVICE_NAME}" 2>/dev/null \
      | jq -r '[.[] | select(.Health == "healthy")] | length' 2>/dev/null || echo "0")

    log "Instancias healthy: ${healthy_count}/${target_instances} (${elapsed}/${max_wait}s)"

    if [[ ${healthy_count} -eq ${target_instances} ]]; then
      success "Todas las ${target_instances} instancias están healthy"
      break
    fi

    sleep 10
    elapsed=$((elapsed + 10))
  done

  if [[ ${healthy_count} -lt ${target_instances} ]]; then
    warn "Solo ${healthy_count}/${target_instances} instancias healthy después de ${max_wait}s"
    warn "Verificar manualmente: docker compose ps ${SERVICE_NAME}"
  fi

  # Verificar Nginx
  verify_nginx_upstream "${target_instances}"

  # Mostrar estado final
  echo ""
  log "=== ESTADO FINAL ==="
  docker compose -f "${INFRA_DIR}/docker-compose.yml" ps "${SERVICE_NAME}"

  success "Escalado completado: ${current_instances} → ${target_instances} instancias de ${SERVICE_NAME}"

  # Notificación Slack
  if [[ -n "${SLACK_WEBHOOK_URL:-}" ]]; then
    local action
    [[ ${target_instances} -gt ${current_instances} ]] && action="Scale UP" || action="Scale DOWN"
    curl -sf -X POST -H 'Content-type: application/json' \
      --data "{\"text\": \"${action}: bariatric-api ${current_instances} → ${target_instances} instancias (operador: ${USER:-sistema})\"}" \
      "${SLACK_WEBHOOK_URL}" >/dev/null 2>&1 || true
  fi
}

# =============================================================================
# VERIFICAR NGINX UPSTREAM
# Nginx en docker-compose usa la red interna de Docker para resolver
# el nombre de servicio a todas las instancias (round-robin DNS).
# No se necesita actualizar nginx.conf manualmente en este setup.
# =============================================================================
verify_nginx_upstream() {
  local expected_instances="$1"

  log "Verificando Nginx upstream..."

  # En el setup actual, Nginx resuelve 'bariatric-api' a todas las instancias
  # via Docker DNS. No se necesita actualizar nginx.conf.
  # Verificar que Nginx sigue respondiendo
  local nginx_status
  nginx_status=$(curl -sf -k --max-time 5 -o /dev/null -w "%{http_code}" \
    "https://localhost/actuator/health" 2>/dev/null || echo "000")

  if [[ "${nginx_status}" == "200" ]]; then
    success "Nginx sigue respondiendo tras el escalado (HTTP ${nginx_status})"
    log "Nota: Docker DNS resuelve 'bariatric-api' a las ${expected_instances} instancias automáticamente"
  else
    warn "Nginx respondió HTTP ${nginx_status} — puede necesitar un reload"
    log "Si Nginx no balancea correctamente, ejecutar: docker compose exec nginx nginx -s reload"
  fi
}

# =============================================================================
# MAIN
# =============================================================================
main() {
  init

  # Modo status
  if [[ "${1:-}" == "--status" ]]; then
    show_status
    exit 0
  fi

  # Verificar argumento N
  if [[ $# -eq 0 ]]; then
    echo "Uso: $0 <N>         Escalar a N instancias (1-${MAX_INSTANCES})"
    echo "     $0 --status    Ver estado actual"
    exit 1
  fi

  local target="$1"

  # Validar que es un número
  if ! [[ "${target}" =~ ^[0-9]+$ ]]; then
    error "Argumento inválido: '${target}'. Debe ser un número entre ${MIN_INSTANCES} y ${MAX_INSTANCES}."
    exit 1
  fi

  # Validar rango
  if [[ ${target} -lt ${MIN_INSTANCES} || ${target} -gt ${MAX_INSTANCES} ]]; then
    error "Número de instancias fuera de rango: ${target} (mínimo: ${MIN_INSTANCES}, máximo: ${MAX_INSTANCES})"
    exit 1
  fi

  scale "${target}"
}

main "$@"
