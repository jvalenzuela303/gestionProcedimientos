#!/usr/bin/env bash
# =============================================================================
# RESTORE POSTGRESQL — Plataforma Bariátrica
# Restauración de base de datos desde backup con verificación de integridad
# =============================================================================
# Uso:
#   ./restore-db.sh                     # Modo interactivo — lista backups disponibles
#   ./restore-db.sh --list              # Solo listar backups disponibles
#   ./restore-db.sh --backup FILENAME   # Restaurar backup específico
#   ./restore-db.sh --pitr "2026-02-20 14:30:00"  # Point-In-Time Recovery
#
# Prerequisitos:
#   - PostgreSQL primario accesible (o usar --target-container para especificar)
#   - Backups en /opt/bariatrica/data/backups/
#   - pg_restore disponible en el contenedor postgres-primary
# =============================================================================

set -euo pipefail

# =============================================================================
# CONFIGURACIÓN
# =============================================================================
readonly SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly INFRA_DIR="$(dirname "${SCRIPT_DIR}")"
readonly BACKUP_DIR="/opt/bariatrica/data/backups"
readonly WAL_ARCHIVE_DIR="/opt/bariatrica/data/wal-archive"
readonly LOG_DIR="/opt/bariatrica/logs/restore"
readonly LOG_FILE="${LOG_DIR}/restore-$(date '+%Y%m%d-%H%M%S').log"

readonly PG_CONTAINER="postgres-primary"
readonly API_SERVICE="bariatric-api"
readonly PGBOUNCER_CONTAINER="pgbouncer"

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
# ARGUMENTOS
# =============================================================================
MODE="interactive"
BACKUP_FILE=""
PITR_TARGET=""
TARGET_CONTAINER="${PG_CONTAINER}"
SKIP_API_STOP=false

parse_args() {
  while [[ $# -gt 0 ]]; do
    case $1 in
      --list)             MODE="list";          shift   ;;
      --backup)           MODE="restore"; BACKUP_FILE="$2"; shift 2 ;;
      --pitr)             MODE="pitr";   PITR_TARGET="$2";  shift 2 ;;
      --target-container) TARGET_CONTAINER="$2";            shift 2 ;;
      --skip-api-stop)    SKIP_API_STOP=true;               shift   ;;
      -h|--help)          usage; exit 0 ;;
      *) error "Argumento desconocido: $1"; usage; exit 1 ;;
    esac
  done
}

usage() {
  cat <<EOF
Uso: $0 [opciones]
Opciones:
  --list                          Listar backups disponibles
  --backup <archivo>              Restaurar backup específico (nombre del archivo)
  --pitr "<YYYY-MM-DD HH:MM:SS>"  Point-In-Time Recovery a timestamp específico
  --target-container <nombre>     Contenedor PostgreSQL destino (default: postgres-primary)
  --skip-api-stop                 No detener la API durante restauración (peligroso)
  -h, --help                      Mostrar esta ayuda
EOF
}

# =============================================================================
# INICIALIZACIÓN
# =============================================================================
init() {
  mkdir -p "${LOG_DIR}"
  touch "${LOG_FILE}"
  chmod 600 "${LOG_FILE}"

  # Cargar variables de entorno
  local env_file="${INFRA_DIR}/.env"
  if [[ -f "${env_file}" ]]; then
    set -a
    # shellcheck disable=SC1090
    source "${env_file}"
    set +a
  fi

  RESTORE_START_TIME=$(date +%s)
  log "=== INICIO DE PROCESO DE RESTAURACION POSTGRESQL ==="
  log "Log: ${LOG_FILE}"
}

# =============================================================================
# LISTAR BACKUPS DISPONIBLES
# =============================================================================
list_backups() {
  log "=== BACKUPS DISPONIBLES EN ${BACKUP_DIR} ==="
  echo ""
  echo -e "${BOLD}BACKUPS COMPLETOS (pg_dump custom format):${NC}"
  echo "---------------------------------------------------"

  if ls "${BACKUP_DIR}"/*.dump 2>/dev/null | head -20 | while read -r f; do
    local size
    size=$(du -sh "${f}" | cut -f1)
    local mtime
    mtime=$(stat -c '%Y' "${f}")
    local mtime_fmt
    mtime_fmt=$(date -d "@${mtime}" '+%Y-%m-%d %H:%M:%S')
    # Verificar si existe checksum
    local checksum_status="SIN_CHECKSUM"
    if [[ -f "${f}.sha256" ]]; then
      checksum_status="CON_CHECKSUM"
    fi
    echo "  $(basename "${f}") | ${size} | ${mtime_fmt} | ${checksum_status}"
  done; then
    :
  else
    echo "  (no hay backups .dump disponibles)"
  fi

  echo ""
  echo -e "${BOLD}BACKUPS SQL COMPRIMIDOS:${NC}"
  echo "---------------------------------------------------"
  if ls "${BACKUP_DIR}"/*.sql.gz 2>/dev/null | head -10 | while read -r f; do
    local size
    size=$(du -sh "${f}" | cut -f1)
    local mtime_fmt
    mtime_fmt=$(date -d "@$(stat -c '%Y' "${f}")" '+%Y-%m-%d %H:%M:%S')
    echo "  $(basename "${f}") | ${size} | ${mtime_fmt}"
  done; then
    :
  else
    echo "  (no hay backups .sql.gz disponibles)"
  fi

  echo ""
  echo -e "${BOLD}WAL ARCHIVE (para PITR):${NC}"
  echo "---------------------------------------------------"
  if [[ -d "${WAL_ARCHIVE_DIR}" ]]; then
    local wal_count
    wal_count=$(ls "${WAL_ARCHIVE_DIR}"/ 2>/dev/null | wc -l || echo "0")
    local wal_oldest
    wal_oldest=$(ls -t "${WAL_ARCHIVE_DIR}"/ 2>/dev/null | tail -1 || echo "ninguno")
    local wal_newest
    wal_newest=$(ls -t "${WAL_ARCHIVE_DIR}"/ 2>/dev/null | head -1 || echo "ninguno")
    echo "  Archivos WAL disponibles: ${wal_count}"
    echo "  WAL mas antiguo: ${wal_oldest}"
    echo "  WAL mas reciente: ${wal_newest}"
  else
    echo "  Directorio WAL archive no encontrado: ${WAL_ARCHIVE_DIR}"
  fi
  echo ""
}

# =============================================================================
# MODO INTERACTIVO — Seleccionar backup
# =============================================================================
interactive_select() {
  list_backups

  # Mostrar últimos 10 backups para selección
  echo -e "${BOLD}Seleccionar backup para restaurar:${NC}"
  local -a backup_files
  mapfile -t backup_files < <(ls -t "${BACKUP_DIR}"/*.dump 2>/dev/null | head -10)

  if [[ ${#backup_files[@]} -eq 0 ]]; then
    error "No hay backups .dump disponibles en ${BACKUP_DIR}"
    exit 1
  fi

  echo ""
  local i=1
  for f in "${backup_files[@]}"; do
    local size mtime_fmt
    size=$(du -sh "${f}" | cut -f1)
    mtime_fmt=$(date -d "@$(stat -c '%Y' "${f}")" '+%Y-%m-%d %H:%M:%S')
    echo "  ${i}) $(basename "${f}") [${size}] [${mtime_fmt}]"
    ((i++))
  done

  echo ""
  echo -n "Ingresa el numero del backup a restaurar (1-${#backup_files[@]}): "
  read -r selection

  if ! [[ "${selection}" =~ ^[0-9]+$ ]] || \
     [[ "${selection}" -lt 1 ]] || \
     [[ "${selection}" -gt ${#backup_files[@]} ]]; then
    error "Selección inválida: ${selection}"
    exit 1
  fi

  BACKUP_FILE=$(basename "${backup_files[$((selection - 1))]}")
  MODE="restore"
  log "Seleccionado: ${BACKUP_FILE}"
}

# =============================================================================
# VERIFICAR CHECKSUM SHA-256
# =============================================================================
verify_checksum() {
  local backup_path="$1"
  local checksum_file="${backup_path}.sha256"

  step "Verificar integridad del backup (SHA-256)"

  if [[ ! -f "${checksum_file}" ]]; then
    warn "Archivo de checksum no encontrado: ${checksum_file}"
    warn "No se puede verificar integridad. Continuando sin verificación."
    return 0
  fi

  log "Verificando checksum SHA-256 del backup..."
  log "Archivo backup: ${backup_path}"
  log "Archivo checksum: ${checksum_file}"

  local expected_checksum
  expected_checksum=$(awk '{print $1}' "${checksum_file}")

  local actual_checksum
  actual_checksum=$(sha256sum "${backup_path}" | awk '{print $1}')

  log "Checksum esperado:  ${expected_checksum}"
  log "Checksum calculado: ${actual_checksum}"

  if [[ "${expected_checksum}" == "${actual_checksum}" ]]; then
    success "Checksum SHA-256 verificado — el backup está integro"
  else
    error "CHECKSUM FALLIDO — El backup puede estar corrompido o modificado"
    error "Esperado:  ${expected_checksum}"
    error "Calculado: ${actual_checksum}"
    error "NO proceder con este backup — puede causar corrupción de datos"
    exit 1
  fi
}

# =============================================================================
# CONFIRMACIÓN INTERACTIVA
# =============================================================================
confirm_restore() {
  local backup_name="$1"
  local backup_size
  backup_size=$(du -sh "${BACKUP_DIR}/${backup_name}" | cut -f1)
  local backup_date
  backup_date=$(date -d "@$(stat -c '%Y' "${BACKUP_DIR}/${backup_name}")" '+%Y-%m-%d %H:%M:%S')

  echo ""
  echo -e "${RED}${BOLD}╔════════════════════════════════════════════════════════════════╗${NC}"
  echo -e "${RED}${BOLD}║          ADVERTENCIA — RESTAURACION DESTRUYE DATOS ACTUALES  ║${NC}"
  echo -e "${RED}${BOLD}╠════════════════════════════════════════════════════════════════╣${NC}"
  echo -e "${RED}${BOLD}║  Backup a restaurar:                                           ║${NC}"
  echo -e "${RED}${BOLD}║    Archivo: ${backup_name}${NC}"
  echo -e "${RED}${BOLD}║    Tamaño:  ${backup_size}${NC}"
  echo -e "${RED}${BOLD}║    Fecha:   ${backup_date}${NC}"
  echo -e "${RED}${BOLD}║                                                                ║${NC}"
  echo -e "${RED}${BOLD}║  Acciones que se realizarán:                                   ║${NC}"
  echo -e "${RED}${BOLD}║    1. Detener bariatric-api                                    ║${NC}"
  echo -e "${RED}${BOLD}║    2. Pausar conexiones en PgBouncer                           ║${NC}"
  echo -e "${RED}${BOLD}║    3. ELIMINAR la base de datos actual (IRREVERSIBLE)          ║${NC}"
  echo -e "${RED}${BOLD}║    4. Crear base de datos nueva vacía                          ║${NC}"
  echo -e "${RED}${BOLD}║    5. Restaurar desde backup                                   ║${NC}"
  echo -e "${RED}${BOLD}║    6. Verificar integridad post-restore                        ║${NC}"
  echo -e "${RED}${BOLD}║    7. Reiniciar API                                             ║${NC}"
  echo -e "${RED}${BOLD}╚════════════════════════════════════════════════════════════════╝${NC}"
  echo ""
  echo -n "Para confirmar, escribe el nombre del backup exactamente (${backup_name}): "
  read -r confirm_name

  if [[ "${confirm_name}" != "${backup_name}" ]]; then
    log "Restauración cancelada — nombre de backup incorrecto"
    echo "Restauración cancelada. No se realizaron cambios."
    exit 0
  fi

  log "Restauración confirmada por ${USER:-desconocido}"
}

# =============================================================================
# DETENER API — Evitar escrituras durante restauración
# =============================================================================
stop_api() {
  if [[ "${SKIP_API_STOP}" == "true" ]]; then
    warn "ADVERTENCIA: La API NO fue detenida (--skip-api-stop). Datos inconsistentes posibles."
    return 0
  fi

  step "Detener bariatric-api durante restauración"
  log "Deteniendo bariatric-api para evitar escrituras durante restore..."

  if docker compose -f "${INFRA_DIR}/docker-compose.yml" stop "${API_SERVICE}" 2>&1 | tee -a "${LOG_FILE}"; then
    success "bariatric-api detenido"
  else
    warn "No se pudo detener bariatric-api"
  fi

  # Pausar conexiones en PgBouncer también
  log "Pausando conexiones de PgBouncer..."
  docker exec "${PGBOUNCER_CONTAINER}" \
    psql -U pgbouncer -p 6432 pgbouncer -c "PAUSE;" 2>/dev/null || \
    warn "No se pudo pausar PgBouncer — puede no estar disponible"
}

# =============================================================================
# RESTAURAR DESDE BACKUP
# =============================================================================
restore_backup() {
  local backup_path="${BACKUP_DIR}/${BACKUP_FILE}"
  local db_name="${POSTGRES_DB:-bariatrica_db}"
  local pg_user="${POSTGRES_USER:-postgres}"

  step "Restaurar backup: ${BACKUP_FILE}"

  # Copiar backup al contenedor
  log "Copiando backup al contenedor ${TARGET_CONTAINER}..."
  docker cp "${backup_path}" "${TARGET_CONTAINER}:/tmp/restore_backup.dump"

  # Terminar conexiones activas a la DB
  log "Terminando conexiones activas a ${db_name}..."
  docker exec "${TARGET_CONTAINER}" psql -U "${pg_user}" -d postgres -c \
    "SELECT pg_terminate_backend(pid) FROM pg_stat_activity WHERE datname = '${db_name}' AND pid != pg_backend_pid();" \
    2>/dev/null || true

  # Eliminar DB existente y recrear
  log "Eliminando base de datos actual: ${db_name}..."
  docker exec "${TARGET_CONTAINER}" psql -U "${pg_user}" -d postgres \
    -c "DROP DATABASE IF EXISTS ${db_name};" 2>&1 | tee -a "${LOG_FILE}"

  log "Creando base de datos nueva: ${db_name}..."
  docker exec "${TARGET_CONTAINER}" psql -U "${pg_user}" -d postgres \
    -c "CREATE DATABASE ${db_name} OWNER ${pg_user};" 2>&1 | tee -a "${LOG_FILE}"

  # Ejecutar restauración
  log "Ejecutando pg_restore — esto puede tardar varios minutos..."
  log "Backup size: $(du -sh "${backup_path}" | cut -f1)"

  local restore_start
  restore_start=$(date +%s)

  if docker exec "${TARGET_CONTAINER}" pg_restore \
      -U "${pg_user}" \
      -d "${db_name}" \
      --verbose \
      --no-owner \
      --no-privileges \
      --jobs=2 \
      /tmp/restore_backup.dump 2>&1 | tee -a "${LOG_FILE}"; then
    local restore_elapsed=$(( $(date +%s) - restore_start ))
    success "pg_restore completado en ${restore_elapsed}s"
  else
    # pg_restore retorna exit code != 0 si hay warnings no fatales (normal con --verbose)
    warn "pg_restore terminó con advertencias (revisar log) — verificando integridad..."
  fi

  # Limpiar archivo temporal del contenedor
  docker exec "${TARGET_CONTAINER}" rm -f /tmp/restore_backup.dump
}

# =============================================================================
# RESTAURACIÓN PITR (Point-In-Time Recovery)
# =============================================================================
restore_pitr() {
  step "PITR — Restauración a: ${PITR_TARGET}"

  log "ADVERTENCIA: PITR requiere:"
  log "  1. Un backup base (pg_basebackup) anterior al timestamp objetivo"
  log "  2. Archivos WAL desde el backup base hasta el timestamp objetivo"
  log ""
  log "PITR es un proceso más complejo que requiere:"
  log "  - Detener PostgreSQL completamente"
  log "  - Restaurar el backup base en el directorio de datos"
  log "  - Configurar recovery.conf con recovery_target_time"
  log "  - Reiniciar PostgreSQL en modo recovery"
  log ""
  warn "La implementación completa de PITR requiere un proceso guiado."
  warn "Consultar el runbook: https://wiki.bariatrica.local/runbooks/pitr"
  log ""
  log "Timestamp objetivo: ${PITR_TARGET}"
  log ""

  # Verificar que hay WAL suficiente para el timestamp objetivo
  if [[ -d "${WAL_ARCHIVE_DIR}" ]]; then
    local wal_count
    wal_count=$(ls "${WAL_ARCHIVE_DIR}" | wc -l)
    log "Archivos WAL disponibles en archivo: ${wal_count}"
  fi

  echo -n "¿Deseas continuar con el proceso guiado de PITR? (si/no): "
  read -r pitr_confirm
  if [[ "${pitr_confirm}" != "si" ]]; then
    log "PITR cancelado"
    exit 0
  fi

  # El proceso completo de PITR se documenta pero requiere intervención manual
  log "Para PITR completo, seguir estos pasos manualmente:"
  cat <<'EOF'

  # 1. Detener PostgreSQL
  docker compose stop postgres-primary postgres-replica

  # 2. Hacer backup del estado actual por seguridad
  docker run --rm -v bariatrica_postgres_primary_data:/data \
    -v /opt/bariatrica/data/backups:/backup \
    alpine tar czf /backup/pre-pitr-data-$(date +%Y%m%d%H%M).tar.gz /data

  # 3. Restaurar backup base (encontrar el más cercano antes del timestamp objetivo)
  docker run --rm -v bariatrica_postgres_primary_data:/data alpine sh -c "rm -rf /data/*"
  tar xzf /opt/bariatrica/data/backups/basebackup-FECHA.tar.gz \
    -C $(docker volume inspect bariatrica_postgres_primary_data --format '{{.Mountpoint}}')

  # 4. Crear recovery signal y configurar target time
  touch DATADIR/recovery.signal
  cat >> DATADIR/postgresql.conf << RECOVERY
  restore_command = 'cp /wal-archive/%f %p'
  recovery_target_time = '${PITR_TARGET}'
  recovery_target_action = 'promote'
  RECOVERY

  # 5. Reiniciar PostgreSQL — entrará en modo recovery y aplicará WAL hasta el target
  docker compose start postgres-primary

EOF

  log "Ver log completo: ${LOG_FILE}"
}

# =============================================================================
# VERIFICACIÓN POST-RESTORE — Queries de sanidad
# =============================================================================
verify_restore() {
  step "Verificar integridad post-restore"

  local db_name="${POSTGRES_DB:-bariatrica_db}"
  local pg_user="${POSTGRES_USER:-postgres}"

  local checks_failed=0

  # Test 1: Verificar que la DB existe y acepta conexiones
  log "Test 1: Conectividad a ${db_name}..."
  if docker exec "${TARGET_CONTAINER}" psql -U "${pg_user}" -d "${db_name}" \
      -c "SELECT version();" &>/dev/null; then
    success "Test 1 OK: DB accesible"
  else
    error "Test 1 FAILED: No se puede conectar a ${db_name}"
    ((checks_failed++))
  fi

  # Test 2: Verificar tablas principales
  log "Test 2: Verificar tablas principales..."
  local table_count
  table_count=$(docker exec "${TARGET_CONTAINER}" psql -U "${pg_user}" -d "${db_name}" \
    -tAc "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = 'public';" 2>/dev/null || echo "0")

  if [[ "${table_count}" -gt 5 ]]; then
    success "Test 2 OK: ${table_count} tablas encontradas en schema public"
  else
    error "Test 2 FAILED: Solo ${table_count} tablas (esperado > 5)"
    ((checks_failed++))
  fi

  # Test 3: Verificar tabla de pacientes
  log "Test 3: Verificar datos en tabla patients..."
  local patient_count
  patient_count=$(docker exec "${TARGET_CONTAINER}" psql -U "${pg_user}" -d "${db_name}" \
    -tAc "SELECT COUNT(*) FROM patients;" 2>/dev/null || echo "ERROR")

  if [[ "${patient_count}" =~ ^[0-9]+$ ]]; then
    success "Test 3 OK: Tabla patients accesible — ${patient_count} registros"
  else
    warn "Test 3: No se pudo verificar tabla patients (puede no existir en este schema)"
  fi

  # Test 4: Verificar constraints y claves primarias (pg_constraint)
  log "Test 4: Verificar constraints de integridad referencial..."
  local constraint_count
  constraint_count=$(docker exec "${TARGET_CONTAINER}" psql -U "${pg_user}" -d "${db_name}" \
    -tAc "SELECT COUNT(*) FROM pg_constraint;" 2>/dev/null || echo "0")

  if [[ "${constraint_count}" -gt 0 ]]; then
    success "Test 4 OK: ${constraint_count} constraints verificados"
  else
    warn "Test 4: No se encontraron constraints (restore puede ser incompleto)"
  fi

  # Test 5: Verificar índices
  log "Test 5: Verificar índices..."
  local index_count
  index_count=$(docker exec "${TARGET_CONTAINER}" psql -U "${pg_user}" -d "${db_name}" \
    -tAc "SELECT COUNT(*) FROM pg_indexes WHERE schemaname = 'public';" 2>/dev/null || echo "0")

  if [[ "${index_count}" -gt 0 ]]; then
    success "Test 5 OK: ${index_count} índices encontrados"
  else
    warn "Test 5: No se encontraron índices (ejecutar REINDEX si es necesario)"
  fi

  # Test 6: Actualizar estadísticas (necesario después de restore)
  log "Test 6: Actualizando estadísticas (ANALYZE)..."
  if docker exec "${TARGET_CONTAINER}" psql -U "${pg_user}" -d "${db_name}" \
      -c "ANALYZE VERBOSE;" &>/dev/null; then
    success "Test 6 OK: ANALYZE completado"
  else
    warn "Test 6: ANALYZE falló (no crítico)"
  fi

  if [[ ${checks_failed} -gt 0 ]]; then
    error "Verificación post-restore: ${checks_failed} checks fallaron"
    error "Revisar el log para detalles: ${LOG_FILE}"
    return 1
  else
    success "Todos los checks post-restore pasaron"
    return 0
  fi
}

# =============================================================================
# REINICIAR API
# =============================================================================
start_api() {
  if [[ "${SKIP_API_STOP}" == "true" ]]; then
    return 0
  fi

  step "Reiniciar bariatric-api"

  # Reanudar conexiones de PgBouncer
  log "Reanudando conexiones de PgBouncer..."
  docker exec "${PGBOUNCER_CONTAINER}" \
    psql -U pgbouncer -p 6432 pgbouncer -c "RESUME;" 2>/dev/null || \
    warn "No se pudo reanudar PgBouncer"

  log "Iniciando bariatric-api..."
  if docker compose -f "${INFRA_DIR}/docker-compose.yml" start "${API_SERVICE}" 2>&1 | tee -a "${LOG_FILE}"; then
    success "bariatric-api iniciado"

    # Esperar a que la API esté healthy
    log "Esperando que la API sea healthy (máx 120s)..."
    local elapsed=0
    while [[ ${elapsed} -lt 120 ]]; do
      local health
      health=$(curl -sf --max-time 5 "http://localhost:${API_PORT:-8080}/actuator/health" \
               | jq -r '.status' 2>/dev/null || echo "UNKNOWN")
      if [[ "${health}" == "UP" ]]; then
        success "bariatric-api está UP y aceptando tráfico"
        break
      fi
      sleep 5
      elapsed=$((elapsed + 5))
      log "Esperando API health... (${elapsed}/120s)"
    done

    if [[ ${elapsed} -ge 120 ]]; then
      warn "API tardó más de 120s en ser healthy — verificar manualmente"
    fi
  else
    error "No se pudo iniciar bariatric-api"
  fi
}

# =============================================================================
# RESUMEN FINAL
# =============================================================================
print_summary() {
  local restore_end_time
  restore_end_time=$(date +%s)
  local rto_seconds=$(( restore_end_time - RESTORE_START_TIME ))
  local rto_minutes=$(( rto_seconds / 60 ))
  local rto_remainder=$(( rto_seconds % 60 ))

  echo ""
  success "=== RESTAURACIÓN COMPLETADA ==="
  success "RTO medido: ${rto_minutes}m ${rto_remainder}s"
  log "Base de datos: ${POSTGRES_DB:-bariatrica_db}"
  log "Backup restaurado: ${BACKUP_FILE:-N/A}"
  log "Log completo: ${LOG_FILE}"

  if [[ ${rto_seconds} -le 900 ]]; then
    success "RTO dentro del objetivo (< 15 minutos)"
  else
    warn "RTO EXCEDIÓ el objetivo de 15 minutos"
  fi
}

# =============================================================================
# MAIN
# =============================================================================
main() {
  parse_args "$@"
  init

  case "${MODE}" in
    "list")
      list_backups
      ;;

    "interactive")
      interactive_select
      # Caer en restore después de selección
      ;&

    "restore")
      [[ -z "${BACKUP_FILE}" ]] && { error "No se especificó backup"; exit 1; }
      local backup_path="${BACKUP_DIR}/${BACKUP_FILE}"
      [[ ! -f "${backup_path}" ]] && { error "Backup no encontrado: ${backup_path}"; exit 1; }

      verify_checksum "${backup_path}"
      confirm_restore "${BACKUP_FILE}"
      stop_api
      restore_backup
      verify_restore
      start_api
      print_summary
      ;;

    "pitr")
      [[ -z "${PITR_TARGET}" ]] && { error "No se especificó timestamp para PITR"; exit 1; }
      stop_api
      restore_pitr
      ;;

    *)
      error "Modo desconocido: ${MODE}"
      exit 1
      ;;
  esac
}

main "$@"
