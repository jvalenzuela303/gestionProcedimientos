#!/bin/bash
# =============================================================================
# Health Check Integral - Plataforma Bariátrica
# Verifica el estado de todos los servicios críticos del stack
# =============================================================================
# USO:
#   bash scripts/health-check.sh              # Verificar todos los servicios
#   bash scripts/health-check.sh --service postgres  # Solo PostgreSQL
#   bash scripts/health-check.sh --quiet      # Sin output, solo exit code
#   bash scripts/health-check.sh --json       # Output en formato JSON
#
# CÓDIGOS DE SALIDA:
#   0 = Todos los servicios saludables
#   1 = Al menos un servicio crítico con problemas
#   2 = Error de configuración del script
#
# INTEGRACIÓN:
#   - Cron: */5 * * * * /opt/bariatric/infrastructure/scripts/health-check.sh >> /var/log/bariatric-health.log 2>&1
#   - Nagios/Zabbix: usar --quiet y verificar exit code
#   - CI/CD: ejecutar antes de deploy para verificar precondiciones
# =============================================================================

set -euo pipefail

# -----------------------------------------------------------------------------
# CONFIGURACIÓN
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BASE_DIR="$(dirname "${SCRIPT_DIR}")"

# Cargar variables de entorno si existe .env
if [ -f "${BASE_DIR}/.env" ]; then
    set -a
    source "${BASE_DIR}/.env"
    set +a
fi

# Configuración de timeouts
TIMEOUT_HTTP=5       # segundos para health checks HTTP
TIMEOUT_TCP=3        # segundos para checks TCP
TIMEOUT_DB=10        # segundos para checks de base de datos

# Credenciales (con defaults para permitir ejecución sin .env)
POSTGRES_ADMIN_USER="${POSTGRES_ADMIN_USER:-postgres}"
POSTGRES_DB="${POSTGRES_DB:-bariatric_db}"
REDIS_PASSWORD="${REDIS_PASSWORD:-}"

# Flags de comportamiento
QUIET=false
JSON_OUTPUT=false
SERVICE_FILTER=""
INCLUDE_WARNINGS=true

# Contadores para reporte final
CHECKS_TOTAL=0
CHECKS_OK=0
CHECKS_WARN=0
CHECKS_FAIL=0

# Array para acumular resultados en modo JSON
declare -A CHECK_RESULTS

# -----------------------------------------------------------------------------
# COLORES Y FORMATEO
# Solo se usan si el output es una terminal (no en pipes ni cron)
# -----------------------------------------------------------------------------
if [ -t 1 ] && [ "${JSON_OUTPUT}" = false ]; then
    RED='\033[0;31m'
    GREEN='\033[0;32m'
    YELLOW='\033[1;33m'
    BLUE='\033[0;34m'
    CYAN='\033[0;36m'
    BOLD='\033[1m'
    NC='\033[0m'  # No Color (reset)
else
    RED=''
    GREEN=''
    YELLOW=''
    BLUE=''
    CYAN=''
    BOLD=''
    NC=''
fi

# -----------------------------------------------------------------------------
# PARSEO DE ARGUMENTOS
# -----------------------------------------------------------------------------
while [[ $# -gt 0 ]]; do
    case $1 in
        --quiet|-q)
            QUIET=true
            shift
            ;;
        --json|-j)
            JSON_OUTPUT=true
            shift
            ;;
        --service|-s)
            SERVICE_FILTER="$2"
            shift 2
            ;;
        --no-warnings)
            INCLUDE_WARNINGS=false
            shift
            ;;
        --help|-h)
            echo "Uso: $0 [--quiet] [--json] [--service SERVICIO] [--no-warnings]"
            echo "Servicios: api, postgres, redis, ollama, nginx, all"
            exit 0
            ;;
        *)
            echo "Argumento desconocido: $1"
            exit 2
            ;;
    esac
done

# -----------------------------------------------------------------------------
# FUNCIONES DE UTILIDAD
# -----------------------------------------------------------------------------

timestamp() {
    date '+%Y-%m-%d %H:%M:%S'
}

log() {
    if [ "${QUIET}" = false ] && [ "${JSON_OUTPUT}" = false ]; then
        echo -e "${CYAN}[$(timestamp)]${NC} $*"
    fi
}

print_header() {
    if [ "${QUIET}" = false ] && [ "${JSON_OUTPUT}" = false ]; then
        echo -e ""
        echo -e "${BOLD}${BLUE}╔══════════════════════════════════════════════════════════╗${NC}"
        echo -e "${BOLD}${BLUE}║     Plataforma Bariátrica - Health Check Integral         ║${NC}"
        echo -e "${BOLD}${BLUE}╚══════════════════════════════════════════════════════════╝${NC}"
        echo -e "  Timestamp: $(timestamp)"
        echo -e "  Host:      $(hostname)"
        echo ""
    fi
}

# Imprimir resultado de un check individual
# $1 = nombre del servicio
# $2 = descripción del check
# $3 = estado: OK | WARN | FAIL
# $4 = mensaje de detalle (opcional)
print_check() {
    local service="$1"
    local description="$2"
    local status="$3"
    local detail="${4:-}"

    CHECKS_TOTAL=$((CHECKS_TOTAL + 1))

    local status_icon=""
    local status_color=""

    case "${status}" in
        OK)
            CHECKS_OK=$((CHECKS_OK + 1))
            status_icon="[OK]"
            status_color="${GREEN}"
            CHECK_RESULTS["${service}"]="ok"
            ;;
        WARN)
            CHECKS_WARN=$((CHECKS_WARN + 1))
            status_icon="[WARN]"
            status_color="${YELLOW}"
            CHECK_RESULTS["${service}"]="warn"
            ;;
        FAIL)
            CHECKS_FAIL=$((CHECKS_FAIL + 1))
            status_icon="[FAIL]"
            status_color="${RED}"
            CHECK_RESULTS["${service}"]="fail"
            ;;
    esac

    if [ "${QUIET}" = false ] && [ "${JSON_OUTPUT}" = false ]; then
        printf "  ${status_color}${status_icon}${NC} %-40s" "${description}"
        if [ -n "${detail}" ]; then
            echo -e " ${detail}"
        else
            echo ""
        fi
    fi
}

# -----------------------------------------------------------------------------
# CHECK: API BACKEND (Spring Boot)
# -----------------------------------------------------------------------------
check_api() {
    log "Verificando API Backend (Spring Boot)..."

    # Check 1: Health endpoint principal
    local health_response
    local http_code

    http_code=$(curl --silent --output /tmp/health_response.json \
        --write-out "%{http_code}" \
        --connect-timeout "${TIMEOUT_HTTP}" \
        --max-time "${TIMEOUT_HTTP}" \
        "http://bariatric-api:8081/actuator/health" 2>/dev/null || echo "000")

    if [ "${http_code}" = "200" ]; then
        local status
        status=$(cat /tmp/health_response.json 2>/dev/null | grep -o '"status":"[^"]*"' | head -1 | cut -d'"' -f4 || echo "UNKNOWN")

        if [ "${status}" = "UP" ]; then
            print_check "api" "API /actuator/health → status=UP" "OK"
        else
            print_check "api" "API /actuator/health → status=${status}" "WARN" "(responde pero no UP)"
        fi
    else
        print_check "api" "API /actuator/health" "FAIL" "(HTTP ${http_code} - servicio no disponible)"
    fi

    # Check 2: Endpoint de API público
    local api_code
    api_code=$(curl --silent --output /dev/null \
        --write-out "%{http_code}" \
        --connect-timeout "${TIMEOUT_HTTP}" \
        --max-time "${TIMEOUT_HTTP}" \
        "http://bariatric-api:8080/api/v1/health" 2>/dev/null || echo "000")

    if [ "${api_code}" = "200" ] || [ "${api_code}" = "401" ]; then
        # 401 es aceptable — el endpoint existe pero requiere autenticación
        print_check "api" "API /api/v1/health accesible" "OK" "(HTTP ${api_code})"
    else
        print_check "api" "API /api/v1/health" "WARN" "(HTTP ${api_code})"
    fi

    # Check 3: Tiempo de respuesta
    local response_time
    response_time=$(curl --silent --output /dev/null \
        --write-out "%{time_total}" \
        --connect-timeout "${TIMEOUT_HTTP}" \
        --max-time "${TIMEOUT_HTTP}" \
        "http://bariatric-api:8081/actuator/health" 2>/dev/null || echo "99")

    # Convertir a milisegundos
    local response_ms
    response_ms=$(echo "${response_time}" | awk '{printf "%.0f", $1 * 1000}')

    if [ "${response_ms}" -lt 300 ]; then
        print_check "api" "API tiempo de respuesta" "OK" "(${response_ms}ms < 300ms SLA)"
    elif [ "${response_ms}" -lt 500 ]; then
        print_check "api" "API tiempo de respuesta" "WARN" "(${response_ms}ms > 300ms SLA objetivo)"
    else
        print_check "api" "API tiempo de respuesta" "FAIL" "(${response_ms}ms > 500ms umbral crítico)"
    fi
}

# -----------------------------------------------------------------------------
# CHECK: POSTGRESQL PRIMARY Y RÉPLICA
# -----------------------------------------------------------------------------
check_postgres() {
    log "Verificando PostgreSQL (Primary + Replica)..."

    # Check 1: Conectividad al primary
    if docker exec bariatric-postgres-primary pg_isready \
        -U "${POSTGRES_ADMIN_USER}" \
        -d "${POSTGRES_DB}" \
        --timeout=5 \
        --quiet 2>/dev/null; then
        print_check "postgres_primary" "PostgreSQL primary pg_isready" "OK"
    else
        print_check "postgres_primary" "PostgreSQL primary pg_isready" "FAIL" "(no acepta conexiones)"
        return
    fi

    # Check 2: Verificar que el primary NO está en recovery (es el primary real)
    local is_primary
    is_primary=$(docker exec bariatric-postgres-primary psql \
        -U "${POSTGRES_ADMIN_USER}" \
        -d "${POSTGRES_DB}" \
        -t -c "SELECT NOT pg_is_in_recovery();" 2>/dev/null | tr -d ' \n' || echo "f")

    if [ "${is_primary}" = "t" ]; then
        print_check "postgres_primary" "PostgreSQL primary en modo lectura/escritura" "OK"
    else
        print_check "postgres_primary" "PostgreSQL primary está en recovery mode" "FAIL" "(debería ser primary, no standby)"
    fi

    # Check 3: Replication lag desde el primary
    local replication_status
    replication_status=$(docker exec bariatric-postgres-primary psql \
        -U "${POSTGRES_ADMIN_USER}" \
        -d "${POSTGRES_DB}" \
        -t -c "SELECT count(*) FROM pg_stat_replication;" 2>/dev/null | tr -d ' \n' || echo "0")

    if [ "${replication_status}" -gt 0 ]; then
        # Calcular lag de replicación
        local repl_lag
        repl_lag=$(docker exec bariatric-postgres-primary psql \
            -U "${POSTGRES_ADMIN_USER}" \
            -d "${POSTGRES_DB}" \
            -t -c "SELECT COALESCE(EXTRACT(EPOCH FROM write_lag)::text, '0') FROM pg_stat_replication LIMIT 1;" \
            2>/dev/null | tr -d ' \n' || echo "0")

        local lag_int
        lag_int=$(echo "${repl_lag}" | awk '{printf "%.0f", $1}')

        if [ "${lag_int}" -lt 30 ]; then
            print_check "postgres_replication" "Replication lag" "OK" "(${lag_int}s — dentro de SLA 30s)"
        elif [ "${lag_int}" -lt 60 ]; then
            print_check "postgres_replication" "Replication lag ELEVADO" "WARN" "(${lag_int}s > 30s SLA)"
        else
            print_check "postgres_replication" "Replication lag CRÍTICO" "FAIL" "(${lag_int}s > 60s — réplica muy atrasada)"
        fi
    else
        print_check "postgres_replication" "Réplicas conectadas al primary" "WARN" "(0 réplicas activas — verificar postgres-replica)"
    fi

    # Check 4: Conectividad a la réplica
    if docker exec bariatric-postgres-replica pg_isready \
        -U "${POSTGRES_ADMIN_USER}" \
        -d "${POSTGRES_DB}" \
        --timeout=5 \
        --quiet 2>/dev/null; then
        print_check "postgres_replica" "PostgreSQL replica pg_isready" "OK"
    else
        print_check "postgres_replica" "PostgreSQL replica pg_isready" "WARN" "(réplica no disponible)"
    fi

    # Check 5: Verificar que la réplica está en modo standby
    local is_replica
    is_replica=$(docker exec bariatric-postgres-replica psql \
        -U "${POSTGRES_ADMIN_USER}" \
        -d "${POSTGRES_DB}" \
        -t -c "SELECT pg_is_in_recovery();" 2>/dev/null | tr -d ' \n' || echo "f")

    if [ "${is_replica}" = "t" ]; then
        print_check "postgres_replica" "PostgreSQL replica en hot standby" "OK"
    else
        print_check "postgres_replica" "PostgreSQL replica modo standby" "WARN" "(no está en recovery mode)"
    fi

    # Check 6: Espacio en disco del volumen de PostgreSQL
    local disk_usage
    disk_usage=$(docker exec bariatric-postgres-primary df -h /var/lib/postgresql/data 2>/dev/null | \
        awk 'NR==2{print $5}' | tr -d '%' || echo "0")

    if [ "${disk_usage}" -lt 70 ]; then
        print_check "postgres_disk" "Disco PostgreSQL primary" "OK" "(${disk_usage}% usado)"
    elif [ "${disk_usage}" -lt 80 ]; then
        print_check "postgres_disk" "Disco PostgreSQL primary" "WARN" "(${disk_usage}% usado > 70%)"
    else
        print_check "postgres_disk" "Disco PostgreSQL primary" "FAIL" "(${disk_usage}% usado > 80% CRITICO)"
    fi

    # Check 7: WAL archive (verificar que el directorio no esté creciendo indefinidamente)
    local wal_files_count
    wal_files_count=$(docker exec bariatric-postgres-primary sh -c \
        "ls /var/lib/postgresql/wal-archive/ 2>/dev/null | wc -l" || echo "0")

    if [ "${wal_files_count}" -lt 100 ]; then
        print_check "postgres_wal" "WAL archive archivos" "OK" "(${wal_files_count} archivos)"
    elif [ "${wal_files_count}" -lt 500 ]; then
        print_check "postgres_wal" "WAL archive creciendo" "WARN" "(${wal_files_count} archivos — revisar limpieza)"
    else
        print_check "postgres_wal" "WAL archive muy grande" "FAIL" "(${wal_files_count} archivos — revisar backup y limpieza)"
    fi
}

# -----------------------------------------------------------------------------
# CHECK: REDIS MASTER, REPLICA Y SENTINELS
# -----------------------------------------------------------------------------
check_redis() {
    log "Verificando Redis (Master + Replica + 3 Sentinels)..."

    # Check 1: Redis master PING
    local master_pong
    if [ -n "${REDIS_PASSWORD}" ]; then
        master_pong=$(docker exec bariatric-redis-master redis-cli \
            -a "${REDIS_PASSWORD}" \
            --no-auth-warning \
            ping 2>/dev/null || echo "ERROR")
    else
        master_pong=$(docker exec bariatric-redis-master redis-cli ping 2>/dev/null || echo "ERROR")
    fi

    if [ "${master_pong}" = "PONG" ]; then
        print_check "redis_master" "Redis master PING → PONG" "OK"
    else
        print_check "redis_master" "Redis master PING" "FAIL" "(respuesta: ${master_pong})"
        return
    fi

    # Check 2: Memoria usada por Redis
    local redis_mem_used
    redis_mem_used=$(docker exec bariatric-redis-master redis-cli \
        -a "${REDIS_PASSWORD:-''}" \
        --no-auth-warning \
        info memory 2>/dev/null | grep "used_memory_human:" | cut -d: -f2 | tr -d '\r' || echo "N/A")

    local redis_mem_peak
    redis_mem_peak=$(docker exec bariatric-redis-master redis-cli \
        -a "${REDIS_PASSWORD:-''}" \
        --no-auth-warning \
        info memory 2>/dev/null | grep "used_memory_peak_human:" | cut -d: -f2 | tr -d '\r' || echo "N/A")

    print_check "redis_memory" "Redis memoria usada" "OK" "(${redis_mem_used} / peak: ${redis_mem_peak})"

    # Check 3: Redis replica PING
    local replica_pong
    if [ -n "${REDIS_PASSWORD}" ]; then
        replica_pong=$(docker exec bariatric-redis-replica redis-cli \
            -a "${REDIS_PASSWORD}" \
            --no-auth-warning \
            ping 2>/dev/null || echo "ERROR")
    else
        replica_pong=$(docker exec bariatric-redis-replica redis-cli ping 2>/dev/null || echo "ERROR")
    fi

    if [ "${replica_pong}" = "PONG" ]; then
        print_check "redis_replica" "Redis replica PING → PONG" "OK"
    else
        print_check "redis_replica" "Redis replica PING" "WARN" "(respuesta: ${replica_pong})"
    fi

    # Check 4: Verificar que la réplica está sincronizada
    local repl_status
    repl_status=$(docker exec bariatric-redis-master redis-cli \
        -a "${REDIS_PASSWORD:-''}" \
        --no-auth-warning \
        info replication 2>/dev/null | grep "connected_slaves:" | cut -d: -f2 | tr -d '\r' || echo "0")

    if [ "${repl_status:-0}" -gt 0 ]; then
        print_check "redis_replication" "Redis réplicas conectadas" "OK" "(${repl_status} réplica(s))"
    else
        print_check "redis_replication" "Redis sin réplicas conectadas" "WARN" "(0 réplicas — verificar redis-replica)"
    fi

    # Check 5-7: Sentinels
    for i in 1 2 3; do
        local sentinel_name="bariatric-redis-sentinel-${i}"
        local sentinel_pong
        sentinel_pong=$(docker exec "${sentinel_name}" redis-cli \
            -p 26379 \
            ping 2>/dev/null || echo "ERROR")

        if [ "${sentinel_pong}" = "PONG" ]; then
            # Verificar que el sentinel conoce el master
            local sentinel_master
            sentinel_master=$(docker exec "${sentinel_name}" redis-cli \
                -p 26379 \
                sentinel master mymaster 2>/dev/null | grep -A1 "^ip$" | tail -1 || echo "unknown")

            print_check "redis_sentinel_${i}" "Redis Sentinel ${i} PING + master detectado" "OK" "(master: ${sentinel_master})"
        else
            print_check "redis_sentinel_${i}" "Redis Sentinel ${i} PING" "FAIL" "(respuesta: ${sentinel_pong})"
        fi
    done
}

# -----------------------------------------------------------------------------
# CHECK: OLLAMA AI
# -----------------------------------------------------------------------------
check_ollama() {
    log "Verificando Ollama AI..."

    # Check 1: API /api/tags (lista de modelos cargados)
    local ollama_http
    ollama_http=$(curl --silent --output /tmp/ollama_response.json \
        --write-out "%{http_code}" \
        --connect-timeout "${TIMEOUT_HTTP}" \
        --max-time "${TIMEOUT_HTTP}" \
        "http://bariatric-ollama:11434/api/tags" 2>/dev/null || echo "000")

    if [ "${ollama_http}" = "200" ]; then
        # Contar modelos disponibles
        local model_count
        model_count=$(cat /tmp/ollama_response.json 2>/dev/null | \
            grep -o '"name"' | wc -l || echo "0")

        if [ "${model_count}" -gt 0 ]; then
            print_check "ollama" "Ollama API → modelos disponibles" "OK" "(${model_count} modelo(s) cargado(s))"
        else
            print_check "ollama" "Ollama API responde pero sin modelos" "WARN" "(ejecutar: docker compose --profile init up ollama-init)"
        fi
    else
        print_check "ollama" "Ollama API /api/tags" "FAIL" "(HTTP ${ollama_http})"
    fi

    # Check 2: Tiempo de respuesta de Ollama (API, no inferencia)
    local ollama_time
    ollama_time=$(curl --silent --output /dev/null \
        --write-out "%{time_total}" \
        --connect-timeout "${TIMEOUT_HTTP}" \
        --max-time "${TIMEOUT_HTTP}" \
        "http://bariatric-ollama:11434/api/tags" 2>/dev/null || echo "99")

    local ollama_ms
    ollama_ms=$(echo "${ollama_time}" | awk '{printf "%.0f", $1 * 1000}')

    if [ "${ollama_ms}" -lt 1000 ]; then
        print_check "ollama_response" "Ollama API tiempo de respuesta" "OK" "(${ollama_ms}ms)"
    else
        print_check "ollama_response" "Ollama API tiempo de respuesta lento" "WARN" "(${ollama_ms}ms > 1000ms)"
    fi
}

# -----------------------------------------------------------------------------
# CHECK: NGINX
# -----------------------------------------------------------------------------
check_nginx() {
    log "Verificando Nginx..."

    # Check 1: Health endpoint HTTP
    local nginx_http
    nginx_http=$(curl --silent --output /dev/null \
        --write-out "%{http_code}" \
        --connect-timeout "${TIMEOUT_HTTP}" \
        --max-time "${TIMEOUT_HTTP}" \
        "http://bariatric-nginx:80/health" 2>/dev/null || echo "000")

    if [ "${nginx_http}" = "200" ]; then
        print_check "nginx" "Nginx HTTP /health" "OK"
    else
        print_check "nginx" "Nginx HTTP /health" "FAIL" "(HTTP ${nginx_http})"
    fi

    # Check 2: Redireccionamiento HTTP → HTTPS
    local redirect_code
    redirect_code=$(curl --silent --output /dev/null \
        --write-out "%{http_code}" \
        --connect-timeout "${TIMEOUT_HTTP}" \
        --max-time "${TIMEOUT_HTTP}" \
        "http://bariatric-nginx:80/api/v1/test" 2>/dev/null || echo "000")

    if [ "${redirect_code}" = "301" ]; then
        print_check "nginx" "Nginx HTTP→HTTPS redirect 301" "OK"
    elif [ "${redirect_code}" = "302" ]; then
        print_check "nginx" "Nginx redirect HTTP→HTTPS" "WARN" "(302 temporal, debería ser 301 permanente)"
    else
        print_check "nginx" "Nginx HTTP→HTTPS redirect" "WARN" "(HTTP ${redirect_code})"
    fi

    # Check 3: Verificar que nginx tiene acceso al upstream de Spring Boot
    # (verificación indirecta — si nginx está up y api está up, el proxy funciona)
    local nginx_process
    nginx_process=$(docker exec bariatric-nginx nginx -t 2>&1 || echo "ERROR")

    if echo "${nginx_process}" | grep -q "successful"; then
        print_check "nginx" "Nginx configuración válida" "OK"
    else
        print_check "nginx" "Nginx configuración" "WARN" "(revisar: docker exec bariatric-nginx nginx -t)"
    fi
}

# -----------------------------------------------------------------------------
# CHECK: PGBOUNCER
# -----------------------------------------------------------------------------
check_pgbouncer() {
    log "Verificando PgBouncer..."

    # Check 1: Conectividad TCP a PgBouncer
    if docker exec bariatric-pgbouncer pg_isready \
        -h localhost \
        -p 5432 \
        -U "${POSTGRES_APP_USER:-bariatric_app}" \
        --timeout=5 \
        --quiet 2>/dev/null; then
        print_check "pgbouncer" "PgBouncer acepta conexiones" "OK"
    else
        print_check "pgbouncer" "PgBouncer no responde" "FAIL" "(verificar contenedor bariatric-pgbouncer)"
    fi
}

# -----------------------------------------------------------------------------
# REPORTE FINAL
# -----------------------------------------------------------------------------
print_summary() {
    if [ "${JSON_OUTPUT}" = true ]; then
        echo "{"
        echo "  \"timestamp\": \"$(timestamp)\","
        echo "  \"host\": \"$(hostname)\","
        echo "  \"summary\": {"
        echo "    \"total\": ${CHECKS_TOTAL},"
        echo "    \"ok\": ${CHECKS_OK},"
        echo "    \"warn\": ${CHECKS_WARN},"
        echo "    \"fail\": ${CHECKS_FAIL}"
        echo "  },"
        echo "  \"overall_status\": \"$([ "${CHECKS_FAIL}" -eq 0 ] && echo 'healthy' || echo 'unhealthy')\""
        echo "}"
        return
    fi

    if [ "${QUIET}" = false ]; then
        echo ""
        echo -e "${BOLD}${BLUE}╔══════════════════════════════════════════════════════════╗${NC}"
        echo -e "${BOLD}${BLUE}║                      RESUMEN                             ║${NC}"
        echo -e "${BOLD}${BLUE}╚══════════════════════════════════════════════════════════╝${NC}"
        echo -e "  Total checks:  ${CHECKS_TOTAL}"
        echo -e "  ${GREEN}OK:${NC}            ${CHECKS_OK}"
        echo -e "  ${YELLOW}Warnings:${NC}      ${CHECKS_WARN}"
        echo -e "  ${RED}Failures:${NC}      ${CHECKS_FAIL}"
        echo ""

        if [ "${CHECKS_FAIL}" -eq 0 ] && [ "${CHECKS_WARN}" -eq 0 ]; then
            echo -e "  ${GREEN}${BOLD}ESTADO GENERAL: SALUDABLE${NC}"
        elif [ "${CHECKS_FAIL}" -eq 0 ]; then
            echo -e "  ${YELLOW}${BOLD}ESTADO GENERAL: DEGRADADO (warnings presentes)${NC}"
        else
            echo -e "  ${RED}${BOLD}ESTADO GENERAL: CRÍTICO (${CHECKS_FAIL} fallo(s) detectado(s))${NC}"
        fi
        echo ""
    fi
}

# -----------------------------------------------------------------------------
# EJECUCIÓN PRINCIPAL
# -----------------------------------------------------------------------------
print_header

# Determinar qué servicios verificar
case "${SERVICE_FILTER}" in
    api)
        check_api
        ;;
    postgres|db)
        check_postgres
        ;;
    redis)
        check_redis
        ;;
    ollama|ai)
        check_ollama
        ;;
    nginx|lb)
        check_nginx
        ;;
    pgbouncer|pool)
        check_pgbouncer
        ;;
    all|"")
        # Verificar todos los servicios en orden de dependencia
        check_postgres
        check_pgbouncer
        check_redis
        check_api
        check_nginx
        check_ollama
        ;;
    *)
        echo "Servicio desconocido: ${SERVICE_FILTER}"
        echo "Opciones: api, postgres, redis, ollama, nginx, pgbouncer, all"
        exit 2
        ;;
esac

print_summary

# Código de salida basado en estado
if [ "${CHECKS_FAIL}" -gt 0 ]; then
    exit 1
fi

exit 0
