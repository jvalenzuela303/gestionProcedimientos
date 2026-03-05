#!/usr/bin/env bash
# =============================================================================
# FAILOVER POSTGRESQL — Plataforma Bariátrica
# Procedimiento de failover de emergencia: promote replica → nueva primary
# =============================================================================
# ADVERTENCIA: Este script realiza cambios IRREVERSIBLES en la arquitectura
# de replicación de PostgreSQL. Ejecutar SOLO cuando el primary esté
# confirmadamente caído y no pueda recuperarse rápidamente.
#
# Uso:
#   ./failover-db.sh
#
# Prerequisitos:
#   - postgres-replica está running y replication lag era < 30s antes de la caída
#   - Acceso root/sudo al host Docker
#   - Acceso al contenedor postgres-replica
#
# Proceso:
#   1. Verificar que primary realmente está caído (evitar false positives)
#   2. Verificar estado de la replica
#   3. Confirmación interactiva
#   4. Promover replica a primary
#   5. Actualizar PgBouncer para apuntar a nueva primary
#   6. Verificar escrituras en nueva primary
#   7. Notificar al equipo
#   8. Documentar RTO medido
# =============================================================================

set -euo pipefail

# =============================================================================
# CONFIGURACIÓN
# =============================================================================
readonly SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly INFRA_DIR="$(dirname "${SCRIPT_DIR}")"
readonly LOG_DIR="/opt/bariatrica/logs/failover"
readonly LOG_FILE="${LOG_DIR}/failover-$(date '+%Y%m%d-%H%M%S').log"

# Nombres de contenedores Docker
readonly PRIMARY_CONTAINER="postgres-primary"
readonly REPLICA_CONTAINER="postgres-replica"
readonly PGBOUNCER_CONTAINER="pgbouncer"

# Intentos de verificación del primary (evitar falsos positivos)
readonly PRIMARY_CHECK_RETRIES=5
readonly PRIMARY_CHECK_INTERVAL=6   # segundos entre intentos

# Timeout para comandos dentro de contenedores
readonly CONTAINER_CMD_TIMEOUT=30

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
step()    { echo -e "\n$(date '+%Y-%m-%d %H:%M:%S') ${BOLD}${BLUE}==> PASO $*${NC}" | tee -a "${LOG_FILE}"; }

# =============================================================================
# INICIALIZACIÓN
# =============================================================================
init() {
  mkdir -p "${LOG_DIR}"
  touch "${LOG_FILE}"
  chmod 600 "${LOG_FILE}"   # Logs de failover contienen info sensible

  # Cargar variables de entorno
  local env_file="${INFRA_DIR}/.env"
  if [[ -f "${env_file}" ]]; then
    set -a
    # shellcheck disable=SC1090
    source "${env_file}"
    set +a
  else
    error "Archivo .env no encontrado: ${env_file}"
    exit 1
  fi

  # Timestamp de inicio para medir RTO
  FAILOVER_START_TIME=$(date +%s)

  log "================================================="
  log " INICIANDO PROCEDIMIENTO DE FAILOVER POSTGRESQL"
  log " Operador: ${USER:-desconocido}"
  log " Timestamp: $(date '+%Y-%m-%d %H:%M:%S %Z')"
  log " Log: ${LOG_FILE}"
  log "================================================="
}

# =============================================================================
# PASO 1: VERIFICAR QUE EL PRIMARY REALMENTE ESTÁ CAÍDO
# Múltiples intentos para evitar falsos positivos (red flap, restart temporal)
# =============================================================================
verify_primary_down() {
  step "1/8: Verificar que el primary PostgreSQL está caído"

  log "Realizando ${PRIMARY_CHECK_RETRIES} verificaciones separadas por ${PRIMARY_CHECK_INTERVAL}s..."
  log "Esto tarda $((PRIMARY_CHECK_RETRIES * PRIMARY_CHECK_INTERVAL))s para evitar falsos positivos."

  local failures=0
  for i in $(seq 1 ${PRIMARY_CHECK_RETRIES}); do
    log "Intento ${i}/${PRIMARY_CHECK_RETRIES}..."

    # Verificar si el contenedor está running
    local container_status
    container_status=$(docker inspect -f '{{.State.Status}}' "${PRIMARY_CONTAINER}" 2>/dev/null || echo "not_found")

    if [[ "${container_status}" != "running" ]]; then
      warn "Intento ${i}: Contenedor ${PRIMARY_CONTAINER} no está running (estado: ${container_status})"
      ((failures++))
    else
      # Intentar una query simple a PostgreSQL
      if timeout ${CONTAINER_CMD_TIMEOUT} docker exec "${PRIMARY_CONTAINER}" \
          pg_isready -U "${POSTGRES_USER:-postgres}" -d "${POSTGRES_DB:-bariatrica_db}" \
          -q 2>/dev/null; then
        log "Intento ${i}: Primary RESPONDE — puede ser un false positive"
        log "Si el primary responde, NO proceder con failover."
        if [[ ${i} -eq 1 ]]; then
          echo ""
          warn "ADVERTENCIA: El primary PostgreSQL ESTÁ RESPONDIENDO."
          warn "¿Estás seguro de que necesitas hacer failover?"
          warn "Presiona Ctrl+C para cancelar o espera para continuar la verificación."
          sleep 10
        fi
      else
        warn "Intento ${i}: Primary NO RESPONDE a pg_isready"
        ((failures++))
      fi
    fi

    [[ ${i} -lt ${PRIMARY_CHECK_RETRIES} ]] && sleep ${PRIMARY_CHECK_INTERVAL}
  done

  log "Resultado: ${failures}/${PRIMARY_CHECK_RETRIES} intentos confirmaron que primary está caído"

  if [[ ${failures} -lt ${PRIMARY_CHECK_RETRIES} ]]; then
    warn "El primary respondió en $((PRIMARY_CHECK_RETRIES - failures)) de ${PRIMARY_CHECK_RETRIES} intentos."
    warn "El primary puede estar intermitentemente disponible."
    echo ""
    echo -e "${RED}${BOLD}ADVERTENCIA: El primary puede NO estar completamente caído.${NC}"
    echo "¿Deseas continuar de todas formas? (puede causar split-brain)"
    echo -n "Escribe 'CONTINUAR_DE_TODAS_FORMAS' para proceder: "
    read -r confirm
    if [[ "${confirm}" != "CONTINUAR_DE_TODAS_FORMAS" ]]; then
      log "Failover cancelado por el operador (primary posiblemente disponible)"
      exit 0
    fi
  else
    success "Confirmado: Primary está caído en todos los intentos de verificación"
  fi
}

# =============================================================================
# PASO 2: VERIFICAR ESTADO DE LA REPLICA
# =============================================================================
verify_replica_ready() {
  step "2/8: Verificar estado de la replica"

  # Verificar que la replica está running
  local replica_status
  replica_status=$(docker inspect -f '{{.State.Status}}' "${REPLICA_CONTAINER}" 2>/dev/null || echo "not_found")

  if [[ "${replica_status}" != "running" ]]; then
    error "La replica PostgreSQL NO está running (estado: ${replica_status})"
    error "Sin replica disponible, el failover no es posible."
    error "Opciones de recuperación: restaurar desde backup con restore-db.sh"
    exit 1
  fi
  success "Replica está running"

  # Verificar que la replica responde
  if ! timeout ${CONTAINER_CMD_TIMEOUT} docker exec "${REPLICA_CONTAINER}" \
      pg_isready -U "${POSTGRES_USER:-postgres}" -q 2>/dev/null; then
    error "La replica NO responde a pg_isready"
    exit 1
  fi
  success "Replica responde a pg_isready"

  # Verificar que está en modo standby
  local is_in_recovery
  is_in_recovery=$(timeout ${CONTAINER_CMD_TIMEOUT} docker exec "${REPLICA_CONTAINER}" \
    psql -U "${POSTGRES_USER:-postgres}" -d postgres -tAc "SELECT pg_is_in_recovery();" 2>/dev/null || echo "error")

  if [[ "${is_in_recovery}" == "t" ]]; then
    success "Replica está correctamente en modo standby (pg_is_in_recovery = true)"
  elif [[ "${is_in_recovery}" == "f" ]]; then
    error "La replica YA está en modo primary (pg_is_in_recovery = false)"
    error "Puede haber ocurrido un failover previo no documentado."
    exit 1
  else
    error "No se pudo verificar el estado de recovery de la replica: ${is_in_recovery}"
    exit 1
  fi

  # Verificar lag de replicación (cuántos datos podemos perder)
  local wal_replay_lsn
  local receive_lsn
  wal_replay_lsn=$(timeout ${CONTAINER_CMD_TIMEOUT} docker exec "${REPLICA_CONTAINER}" \
    psql -U "${POSTGRES_USER:-postgres}" -d postgres \
    -tAc "SELECT pg_wal_lsn_diff(pg_last_wal_replay_lsn(), '0/0');" 2>/dev/null || echo "0")
  receive_lsn=$(timeout ${CONTAINER_CMD_TIMEOUT} docker exec "${REPLICA_CONTAINER}" \
    psql -U "${POSTGRES_USER:-postgres}" -d postgres \
    -tAc "SELECT pg_wal_lsn_diff(pg_last_wal_receive_lsn(), '0/0');" 2>/dev/null || echo "0")

  log "LSN de replay WAL: ${wal_replay_lsn}"
  log "LSN de recepcion WAL: ${receive_lsn}"

  local lag_bytes=$(( receive_lsn - wal_replay_lsn ))
  if [[ ${lag_bytes} -gt 0 ]]; then
    warn "Datos WAL recibidos pero no aplicados: ${lag_bytes} bytes (~${lag_bytes} bytes de potencial perdida)"
  else
    success "Replica está al dia — cero lag de aplicacion WAL"
  fi

  log "NOTA: Datos del primary que no llegaron a la replica antes de la caida = perdida potencial irreversible"
}

# =============================================================================
# PASO 3: CONFIRMACIÓN INTERACTIVA
# =============================================================================
confirm_failover() {
  step "3/8: Confirmación interactiva del failover"

  echo ""
  echo -e "${RED}${BOLD}╔════════════════════════════════════════════════════════════════╗${NC}"
  echo -e "${RED}${BOLD}║          ADVERTENCIA — ACCION IRREVERSIBLE                     ║${NC}"
  echo -e "${RED}${BOLD}╠════════════════════════════════════════════════════════════════╣${NC}"
  echo -e "${RED}${BOLD}║  Este failover realizará las siguientes acciones:              ║${NC}"
  echo -e "${RED}${BOLD}║                                                                ║${NC}"
  echo -e "${RED}${BOLD}║  1. Promover postgres-replica a PRIMARY                       ║${NC}"
  echo -e "${RED}${BOLD}║  2. La replica ya NO puede reconectarse al primary original   ║${NC}"
  echo -e "${RED}${BOLD}║  3. El primary original (si vuelve) DEBE ser reconstruido     ║${NC}"
  echo -e "${RED}${BOLD}║  4. Actualizar PgBouncer para apuntar a nueva primary         ║${NC}"
  echo -e "${RED}${BOLD}║                                                                ║${NC}"
  echo -e "${RED}${BOLD}║  Perdida potencial de datos: WAL no replicado antes de caida  ║${NC}"
  echo -e "${RED}${BOLD}╚════════════════════════════════════════════════════════════════╝${NC}"
  echo ""
  echo -e "${YELLOW}Para confirmar el failover, escribe exactamente: ${BOLD}CONFIRMAR_FAILOVER${NC}"
  echo -n "Tu confirmación: "
  read -r confirmation

  if [[ "${confirmation}" != "CONFIRMAR_FAILOVER" ]]; then
    log "Failover cancelado por el operador (confirmación incorrecta)"
    echo "Failover cancelado. No se realizaron cambios."
    exit 0
  fi

  log "Failover confirmado por operador: ${USER:-desconocido} a las $(date '+%Y-%m-%d %H:%M:%S')"
  success "Confirmación recibida — iniciando failover"
}

# =============================================================================
# PASO 4: PROMOVER REPLICA A PRIMARY
# Dos métodos de promoción:
#   Método A: pg_ctl promote (en el filesystem del contenedor)
#   Método B: SELECT pg_promote() via psql (preferido en PostgreSQL 12+)
# =============================================================================
promote_replica() {
  step "4/8: Promover replica PostgreSQL a primary"

  log "Intentando promocion via pg_promote() (PostgreSQL 12+)..."

  local promote_result
  promote_result=$(timeout ${CONTAINER_CMD_TIMEOUT} docker exec "${REPLICA_CONTAINER}" \
    psql -U "${POSTGRES_USER:-postgres}" -d postgres \
    -tAc "SELECT pg_promote(wait => true, wait_seconds => 60);" 2>&1 || echo "ERROR")

  if [[ "${promote_result}" == "t" ]]; then
    success "Replica promovida exitosamente via pg_promote()"
  elif [[ "${promote_result}" == "ERROR"* || "${promote_result}" == *"ERROR"* ]]; then
    warn "pg_promote() falló (${promote_result}). Intentando via pg_ctl..."

    # Método alternativo: pg_ctl promote
    if timeout ${CONTAINER_CMD_TIMEOUT} docker exec "${REPLICA_CONTAINER}" \
        su -c "pg_ctl promote -D /var/lib/postgresql/data" postgres 2>&1 | tee -a "${LOG_FILE}"; then
      success "Replica promovida via pg_ctl promote"
    else
      error "Ambos métodos de promocion fallaron. Verificar logs del contenedor."
      error "docker logs ${REPLICA_CONTAINER}"
      exit 1
    fi
  fi

  # Esperar a que la promoción sea efectiva
  log "Esperando a que la promocion sea efectiva..."
  local max_wait=60
  local elapsed=0
  while [[ ${elapsed} -lt ${max_wait} ]]; do
    local is_in_recovery
    is_in_recovery=$(timeout 5 docker exec "${REPLICA_CONTAINER}" \
      psql -U "${POSTGRES_USER:-postgres}" -d postgres \
      -tAc "SELECT pg_is_in_recovery();" 2>/dev/null || echo "t")

    if [[ "${is_in_recovery}" == "f" ]]; then
      success "Promocion confirmada: replica ya NO está en modo recovery"
      break
    fi
    sleep 2
    elapsed=$((elapsed + 2))
    log "Esperando confirmacion de promocion... (${elapsed}/${max_wait}s)"
  done

  if [[ ${elapsed} -ge ${max_wait} ]]; then
    error "Timeout esperando confirmacion de promocion"
    exit 1
  fi
}

# =============================================================================
# PASO 5: VERIFICAR QUE NUEVA PRIMARY ACEPTA ESCRITURAS
# =============================================================================
verify_new_primary_writes() {
  step "5/8: Verificar que nueva primary acepta escrituras"

  # Crear una tabla de test temporal para verificar escrituras
  local test_result
  test_result=$(timeout ${CONTAINER_CMD_TIMEOUT} docker exec "${REPLICA_CONTAINER}" \
    psql -U "${POSTGRES_USER:-postgres}" -d "${POSTGRES_DB:-bariatrica_db}" \
    -tAc "
      CREATE TABLE IF NOT EXISTS _failover_test (id SERIAL, ts TIMESTAMPTZ DEFAULT NOW());
      INSERT INTO _failover_test DEFAULT VALUES;
      SELECT COUNT(*) FROM _failover_test;
      DROP TABLE _failover_test;
    " 2>&1 || echo "ERROR")

  if [[ "${test_result}" =~ ^[0-9]+$ ]]; then
    success "Nueva primary acepta escrituras (test de INSERT/SELECT/DROP exitoso)"
  else
    error "La nueva primary NO acepta escrituras: ${test_result}"
    error "Estado crítico — intervención manual requerida"
    exit 1
  fi
}

# =============================================================================
# PASO 6: ACTUALIZAR PGBOUNCER
# PgBouncer apunta al primary — necesita apuntar a la nueva primary
# La nueva primary es el contenedor que era la replica
# =============================================================================
update_pgbouncer() {
  step "6/8: Actualizar PgBouncer para apuntar a nueva primary"

  # Verificar que PgBouncer está corriendo
  local pgb_status
  pgb_status=$(docker inspect -f '{{.State.Status}}' "${PGBOUNCER_CONTAINER}" 2>/dev/null || echo "not_found")

  if [[ "${pgb_status}" != "running" ]]; then
    warn "PgBouncer no está running (estado: ${pgb_status})"
    warn "Los clientes de la API no podrán conectarse hasta que PgBouncer se actualice"
    return 1
  fi

  # Método 1: Recargar PgBouncer con nueva configuración
  # En docker-compose, la nueva primary es postgres-replica (mismo contenedor, ahora promovido)
  # PgBouncer en el compose apunta a "postgres-primary" por nombre DNS de Docker.
  # Necesitamos actualizar el DNS alias o la variable de entorno.

  log "Actualizando configuracion de PgBouncer..."

  # Escribir nueva configuración de PgBouncer
  # En el entorno Docker Compose, necesitamos hacer que PgBouncer apunte
  # al contenedor postgres-replica (ahora primary) por su IP directa
  local new_primary_ip
  new_primary_ip=$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' \
    "${REPLICA_CONTAINER}" 2>/dev/null || echo "")

  if [[ -z "${new_primary_ip}" ]]; then
    warn "No se pudo obtener IP de la nueva primary. Intentando via hostname..."
    new_primary_ip="${REPLICA_CONTAINER}"
  fi

  log "Nueva primary IP/hostname: ${new_primary_ip}"

  # Crear archivo de configuración temporal para PgBouncer
  # Apuntar a postgres-replica como nuevo host de PostgreSQL
  docker exec "${PGBOUNCER_CONTAINER}" sh -c "
    sed -i 's/host=postgres-primary/host=${new_primary_ip}/g' /etc/pgbouncer/pgbouncer.ini
  " 2>&1 | tee -a "${LOG_FILE}" || warn "No se pudo modificar pgbouncer.ini directamente"

  # Recargar PgBouncer sin downtime (SIGHUP)
  log "Recargando PgBouncer..."
  if docker exec "${PGBOUNCER_CONTAINER}" \
      psql -U pgbouncer -p 6432 pgbouncer -c "RELOAD;" 2>/dev/null; then
    success "PgBouncer recargado exitosamente"
  else
    # Alternativa: reiniciar PgBouncer
    warn "RELOAD falló — reiniciando PgBouncer..."
    if docker compose -f "${INFRA_DIR}/docker-compose.yml" restart pgbouncer; then
      success "PgBouncer reiniciado"
      sleep 5   # Dar tiempo para que PgBouncer reconecte
    else
      error "No se pudo recargar ni reiniciar PgBouncer"
      error "La API no puede conectarse a la base de datos hasta que PgBouncer sea corregido"
    fi
  fi

  # Verificar que PgBouncer conecta a la nueva primary
  log "Verificando conectividad de PgBouncer con nueva primary..."
  local pgb_test
  pgb_test=$(docker exec "${PGBOUNCER_CONTAINER}" \
    psql -U "${POSTGRES_USER:-postgres}" \
    -h localhost -p 6432 \
    -d "${POSTGRES_DB:-bariatrica_db}" \
    -tAc "SELECT current_timestamp;" 2>/dev/null || echo "ERROR")

  if [[ "${pgb_test}" == "ERROR" ]]; then
    error "PgBouncer no puede conectarse a la nueva primary"
    warn "La API estará degradada hasta que PgBouncer sea configurado manualmente"
  else
    success "PgBouncer conectado exitosamente a la nueva primary"
  fi
}

# =============================================================================
# PASO 7: REINICIAR LA API PARA RECONECTAR AL NUEVO PRIMARY
# HikariCP puede tener conexiones al primary caído en caché
# =============================================================================
restart_api_connections() {
  step "7/8: Forzar reconexion de la API a nueva primary"

  log "Reiniciando conexiones de la API a PostgreSQL..."

  # Opcion 1: Resetear conexiones del pool en PgBouncer
  docker exec "${PGBOUNCER_CONTAINER}" \
    psql -U pgbouncer -p 6432 pgbouncer \
    -c "RECONNECT ${POSTGRES_DB:-bariatrica_db};" 2>/dev/null || true

  # Opcion 2: Reiniciar la API para que HikariCP reconecte
  # Comentado: el reinicio de la API puede causar downtime
  # Si HikariCP tiene connection-timeout correctamente configurado, reconectará solo
  # docker compose -f "${INFRA_DIR}/docker-compose.yml" restart bariatric-api

  log "Las conexiones de la API deberían reconectarse automáticamente en ~30s"
  log "Si no reconectan, ejecutar: docker compose restart bariatric-api"
}

# =============================================================================
# PASO 8: NOTIFICACIÓN Y DOCUMENTACIÓN
# =============================================================================
notify_and_document() {
  step "8/8: Notificación al equipo y documentación"

  local failover_end_time
  failover_end_time=$(date +%s)
  local rto_seconds=$(( failover_end_time - FAILOVER_START_TIME ))
  local rto_minutes=$(( rto_seconds / 60 ))
  local rto_remainder=$(( rto_seconds % 60 ))

  success "=== FAILOVER COMPLETADO ==="
  success "RTO medido: ${rto_minutes}m ${rto_remainder}s (objetivo: < 15 minutos)"
  log "Nueva primary: contenedor ${REPLICA_CONTAINER} (promovido de replica)"
  log "Primary original: ${PRIMARY_CONTAINER} (CAÍDO — debe reconstruirse como nueva replica)"

  if [[ ${rto_seconds} -le 900 ]]; then
    success "RTO dentro del objetivo (< 15 minutos)"
  else
    warn "RTO EXCEDIÓ el objetivo de 15 minutos (${rto_minutes}m ${rto_remainder}s)"
  fi

  # Escribir resumen del failover
  local summary_file="${LOG_DIR}/failover-summary-$(date '+%Y%m%d-%H%M%S').txt"
  cat > "${summary_file}" <<EOF
RESUMEN DE FAILOVER POSTGRESQL
================================
Fecha/Hora inicio:    $(date -d "@${FAILOVER_START_TIME}" '+%Y-%m-%d %H:%M:%S %Z')
Fecha/Hora fin:       $(date '+%Y-%m-%d %H:%M:%S %Z')
RTO medido:           ${rto_minutes}m ${rto_remainder}s
Operador:             ${USER:-desconocido}

PRIMARY ORIGINAL:     ${PRIMARY_CONTAINER} (CAIDO)
NUEVA PRIMARY:        ${REPLICA_CONTAINER} (PROMOVIDO)

ACCIONES PENDIENTES:
1. Reconstruir ${PRIMARY_CONTAINER} como nueva replica usando pg_basebackup
2. Actualizar docker-compose.yml si los nombres de contenedores cambian
3. Verificar que PgBouncer apunta correctamente a la nueva primary
4. Ejecutar health checks completos del sistema
5. Documentar incidente en el sistema de tickets

COMANDOS PARA RECONSTRUIR REPLICA:
docker compose stop postgres-primary
docker volume rm bariatrica_postgres_primary_data
docker compose up -d postgres-primary   # se reconstruirá desde la nueva primary

LOG COMPLETO: ${LOG_FILE}
EOF

  log "Resumen guardado en: ${summary_file}"

  # Notificación a Slack
  if [[ -n "${SLACK_WEBHOOK_URL:-}" ]]; then
    local payload
    payload=$(cat <<EOF
{
  "attachments": [{
    "color": "#FFA500",
    "title": "FAILOVER POSTGRESQL EJECUTADO — Plataforma Bariatrica",
    "fields": [
      {"title": "RTO", "value": "${rto_minutes}m ${rto_remainder}s", "short": true},
      {"title": "Nueva Primary", "value": "${REPLICA_CONTAINER}", "short": true},
      {"title": "Primary Caida", "value": "${PRIMARY_CONTAINER}", "short": true},
      {"title": "Operador", "value": "${USER:-desconocido}", "short": true},
      {"title": "Acciones Pendientes", "value": "1. Reconstruir replica\n2. Verificar PgBouncer\n3. Documentar incidente", "short": false}
    ],
    "footer": "Log: ${LOG_FILE}"
  }]
}
EOF
    )
    curl -sf -X POST -H 'Content-type: application/json' \
      --data "${payload}" "${SLACK_WEBHOOK_URL}" >/dev/null 2>&1 || true
    log "Notificación enviada a Slack"
  fi

  echo ""
  echo -e "${YELLOW}${BOLD}ACCIONES MANUALES REQUERIDAS DESPUÉS DEL FAILOVER:${NC}"
  echo "1. Reconstruir ${PRIMARY_CONTAINER} como nueva replica:"
  echo "   docker compose stop postgres-primary"
  echo "   docker volume rm bariatrica_postgres_primary_data"
  echo "   docker compose up -d postgres-primary"
  echo ""
  echo "2. Verificar replicación:"
  echo "   docker exec ${REPLICA_CONTAINER} psql -U postgres -c 'SELECT * FROM pg_stat_replication;'"
  echo ""
  echo "3. Verificar salud completa:"
  echo "   ${SCRIPT_DIR}/health-check.sh"
  echo ""
  echo -e "Log completo: ${LOG_FILE}"
}

# =============================================================================
# MAIN
# =============================================================================
main() {
  init
  verify_primary_down
  verify_replica_ready
  confirm_failover
  promote_replica
  verify_new_primary_writes
  update_pgbouncer
  restart_api_connections
  notify_and_document
}

main "$@"
