#!/bin/bash
# =============================================================================
# Backup de Base de Datos - Plataforma Bariátrica
# =============================================================================
# MODOS:
#   hourly    - pg_dump completo, retener 24 copias (1 día de historia)
#   daily     - pg_dump completo, retener 7 copias (1 semana)
#   weekly    - pg_dump completo, retener 4 copias (1 mes)
#   pre-deploy- backup inmediato antes de un deploy (sin retención automática)
#
# USO:
#   bash scripts/backup-db.sh hourly
#   bash scripts/backup-db.sh daily
#   bash scripts/backup-db.sh weekly
#   bash scripts/backup-db.sh pre-deploy [version]
#
# CRON RECOMENDADO (agregar con: crontab -e):
#   0 * * * *       /opt/bariatric/infrastructure/scripts/backup-db.sh hourly  >> /var/log/bariatric-backup.log 2>&1
#   0 2 * * *       /opt/bariatric/infrastructure/scripts/backup-db.sh daily   >> /var/log/bariatric-backup.log 2>&1
#   0 3 * * 0       /opt/bariatric/infrastructure/scripts/backup-db.sh weekly  >> /var/log/bariatric-backup.log 2>&1
#
# PREREQUISITOS:
#   - postgresql-client instalado en el host: sudo apt-get install -y postgresql-client
#   - Variables de entorno: POSTGRES_DB, POSTGRES_ADMIN_USER, POSTGRES_ADMIN_PASSWORD
#   - Directorio de backup creado: sudo mkdir -p /opt/bariatric/backups/{hourly,daily,weekly,pre-deploy}
# =============================================================================

set -euo pipefail

# -----------------------------------------------------------------------------
# CONFIGURACIÓN
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BASE_DIR="$(dirname "${SCRIPT_DIR}")"

# Cargar variables de entorno
if [ -f "${BASE_DIR}/.env" ]; then
    set -a
    source "${BASE_DIR}/.env"
    set +a
fi

# Variables requeridas (fallan rápido si no están definidas)
: "${POSTGRES_DB:?ERROR: POSTGRES_DB no está definida. Revisar .env}"
: "${POSTGRES_ADMIN_USER:?ERROR: POSTGRES_ADMIN_USER no está definida. Revisar .env}"
: "${POSTGRES_ADMIN_PASSWORD:?ERROR: POSTGRES_ADMIN_PASSWORD no está definida. Revisar .env}"

# Directorio base de backups
BACKUP_ROOT="${BACKUP_DIR:-/opt/bariatric/backups}"

# Retención por tipo (número de backups a mantener)
RETENTION_HOURLY="${BACKUP_RETENTION_HOURLY:-24}"
RETENTION_DAILY="${BACKUP_RETENTION_DAILY:-7}"
RETENTION_WEEKLY="${BACKUP_RETENTION_WEEKLY:-4}"

# Host de PostgreSQL (dentro de Docker, usar el nombre del contenedor)
# Para ejecutar desde el host, se necesita acceso al puerto expuesto
POSTGRES_HOST="${POSTGRES_HOST:-localhost}"
POSTGRES_PORT="${POSTGRES_PORT:-5432}"

# Timestamp para nombre de archivo
TIMESTAMP=$(date '+%Y%m%d_%H%M%S')
DATE_SHORT=$(date '+%Y%m%d')
HOUR=$(date '+%H')

# Modo (argumento CLI)
MODE="${1:-}"
DEPLOY_VERSION="${2:-unknown}"

# -----------------------------------------------------------------------------
# LOGGING
# -----------------------------------------------------------------------------

LOG_FILE="${BACKUP_ROOT}/backup.log"

log() {
    local level="$1"
    local message="${*:2}"
    local entry="[$(date '+%Y-%m-%d %H:%M:%S')] [${level}] [BACKUP-${MODE^^}] ${message}"
    echo "${entry}"
    echo "${entry}" >> "${LOG_FILE}" 2>/dev/null || true
}

log_success() { log "SUCCESS" "$*"; }
log_info()    { log "INFO"    "$*"; }
log_warn()    { log "WARN"    "$*"; }
log_error()   { log "ERROR"   "$*"; }

# -----------------------------------------------------------------------------
# VERIFICAR PREREQUISITOS
# -----------------------------------------------------------------------------
check_prerequisites() {
    log_info "Verificando prerequisitos..."

    # Verificar pg_dump
    if ! command -v pg_dump &>/dev/null; then
        log_error "pg_dump no encontrado. Instalar: sudo apt-get install -y postgresql-client"
        exit 1
    fi

    local pg_version
    pg_version=$(pg_dump --version | head -1)
    log_info "pg_dump version: ${pg_version}"

    # Verificar conectividad a PostgreSQL
    if ! PGPASSWORD="${POSTGRES_ADMIN_PASSWORD}" pg_isready \
        --host="${POSTGRES_HOST}" \
        --port="${POSTGRES_PORT}" \
        --username="${POSTGRES_ADMIN_USER}" \
        --timeout=10 \
        --quiet 2>/dev/null; then
        log_error "No se puede conectar a PostgreSQL en ${POSTGRES_HOST}:${POSTGRES_PORT}"
        log_error "Verificar que el contenedor está corriendo y el puerto está accesible"
        exit 1
    fi

    log_info "Conexión a PostgreSQL verificada correctamente."

    # Verificar espacio en disco (mínimo 5GB libre)
    local available_kb
    available_kb=$(df -k "${BACKUP_ROOT}" | awk 'NR==2{print $4}')
    local available_gb
    available_gb=$(echo "${available_kb}" | awk '{printf "%.1f", $1/1024/1024}')

    if [ "${available_kb}" -lt 5242880 ]; then  # 5GB en KB
        log_warn "Espacio en disco bajo en ${BACKUP_ROOT}: ${available_gb}GB disponible"
        log_warn "Se recomienda al menos 5GB libres para backups seguros"
        # Continuar con warning pero no abortar
    else
        log_info "Espacio en disco disponible: ${available_gb}GB"
    fi
}

# -----------------------------------------------------------------------------
# FUNCIÓN PRINCIPAL: REALIZAR BACKUP
# $1 = directorio destino del backup
# $2 = prefijo del nombre de archivo
# -----------------------------------------------------------------------------
perform_backup() {
    local backup_dir="$1"
    local prefix="$2"
    local backup_file="${backup_dir}/${prefix}_${POSTGRES_DB}_${TIMESTAMP}.dump"
    local checksum_file="${backup_file}.sha256"

    # Crear directorio si no existe
    mkdir -p "${backup_dir}"

    log_info "Iniciando backup..."
    log_info "  Base de datos: ${POSTGRES_DB}"
    log_info "  Destino:       ${backup_file}"
    log_info "  Host:          ${POSTGRES_HOST}:${POSTGRES_PORT}"

    local start_time
    start_time=$(date +%s)

    # -------------------------------------------------------------------------
    # pg_dump: backup en formato custom (-Fc)
    # Ventajas del formato custom:
    #   - Comprimido (reduce espacio ~80%)
    #   - Permite restauración selectiva de tablas
    #   - Compatible con pg_restore para restauración paralela
    #   - Incluye toda la estructura + datos
    # -------------------------------------------------------------------------
    PGPASSWORD="${POSTGRES_ADMIN_PASSWORD}" pg_dump \
        --host="${POSTGRES_HOST}" \
        --port="${POSTGRES_PORT}" \
        --username="${POSTGRES_ADMIN_USER}" \
        --dbname="${POSTGRES_DB}" \
        --format=custom \
        --compress=9 \
        --no-password \
        --verbose \
        --file="${backup_file}" 2>&1 | while IFS= read -r line; do
            log_info "pg_dump: ${line}"
        done

    # Verificar que el archivo fue creado y tiene tamaño > 0
    if [ ! -f "${backup_file}" ] || [ ! -s "${backup_file}" ]; then
        log_error "El archivo de backup no fue creado o está vacío: ${backup_file}"
        exit 1
    fi

    local end_time
    end_time=$(date +%s)
    local duration=$((end_time - start_time))

    local file_size
    file_size=$(du -sh "${backup_file}" | cut -f1)

    log_info "Backup completado en ${duration}s, tamaño: ${file_size}"

    # -------------------------------------------------------------------------
    # VERIFICACIÓN DE INTEGRIDAD: Checksum SHA-256
    # Permite detectar corrupción del archivo de backup antes de necesitarlo
    # Verificar con: sha256sum -c backup.dump.sha256
    # -------------------------------------------------------------------------
    log_info "Calculando checksum SHA-256..."

    sha256sum "${backup_file}" > "${checksum_file}"
    local checksum
    checksum=$(cat "${checksum_file}" | cut -d' ' -f1)

    log_info "SHA-256: ${checksum}"
    log_info "Checksum guardado en: ${checksum_file}"

    # Verificar checksum inmediatamente (detecta error de escritura a disco)
    if sha256sum --check "${checksum_file}" --quiet 2>/dev/null; then
        log_success "Verificación de integridad: PASÓ"
    else
        log_error "Verificación de integridad: FALLÓ — el archivo puede estar corrupto"
        log_error "Backup archivo: ${backup_file}"
        rm -f "${backup_file}" "${checksum_file}"
        exit 1
    fi

    # -------------------------------------------------------------------------
    # VERIFICACIÓN ADICIONAL: Intentar listar el contenido del backup
    # Esto valida que pg_dump generó un archivo válido (no solo que existe)
    # -------------------------------------------------------------------------
    log_info "Verificando estructura del archivo de backup..."

    if PGPASSWORD="${POSTGRES_ADMIN_PASSWORD}" pg_restore \
        --list \
        "${backup_file}" > /dev/null 2>&1; then
        log_success "Estructura del backup: VÁLIDA"
    else
        log_warn "No se pudo verificar la estructura del backup con pg_restore --list"
        log_warn "El backup podría ser válido pero requiere verificación manual"
    fi

    # -------------------------------------------------------------------------
    # UPLOAD A S3 (OPCIONAL)
    # Descomentar y configurar AWS_S3_BUCKET en .env para backup offsite
    # -------------------------------------------------------------------------
    # if [ -n "${AWS_S3_BUCKET:-}" ]; then
    #     log_info "Subiendo backup a S3: ${AWS_S3_BUCKET}"
    #
    #     if command -v aws &>/dev/null; then
    #         aws s3 cp "${backup_file}" "${AWS_S3_BUCKET}/${MODE}/" \
    #             --storage-class STANDARD_IA \
    #             --sse aws:kms \
    #             --quiet
    #
    #         aws s3 cp "${checksum_file}" "${AWS_S3_BUCKET}/${MODE}/" \
    #             --quiet
    #
    #         log_success "Backup subido a S3: ${AWS_S3_BUCKET}/${MODE}/"
    #     else
    #         log_warn "aws CLI no encontrado. Instalar: sudo apt-get install -y awscli"
    #     fi
    # fi

    # Retornar el path del archivo para uso posterior
    echo "${backup_file}"
}

# -----------------------------------------------------------------------------
# FUNCIÓN: LIMPIAR BACKUPS ANTIGUOS
# $1 = directorio de backups
# $2 = número de backups a retener
# $3 = patrón de archivos a buscar (ej: "*.dump")
# -----------------------------------------------------------------------------
cleanup_old_backups() {
    local backup_dir="$1"
    local retention="$2"
    local pattern="${3:-*.dump}"

    log_info "Limpiando backups antiguos en ${backup_dir} (retener: ${retention})..."

    # Contar archivos actuales
    local current_count
    current_count=$(find "${backup_dir}" -maxdepth 1 -name "${pattern}" | wc -l)

    if [ "${current_count}" -le "${retention}" ]; then
        log_info "Archivos actuales (${current_count}) <= retención (${retention}). Sin limpieza necesaria."
        return
    fi

    # Eliminar los archivos más antiguos que excedan el límite de retención
    # ls -t ordena por fecha (más reciente primero), tail toma los más viejos
    local to_delete=$((current_count - retention))

    log_info "Eliminando ${to_delete} backup(s) antiguo(s)..."

    ls -t "${backup_dir}"/${pattern} 2>/dev/null | \
        tail -n "${to_delete}" | \
        while read -r old_file; do
            log_info "Eliminando: $(basename ${old_file})"
            rm -f "${old_file}" "${old_file}.sha256" 2>/dev/null || true
        done

    log_info "Limpieza completada. Backups retenidos: ${retention}"
}

# -----------------------------------------------------------------------------
# FUNCIÓN: REGISTRAR RESULTADO EN LOG ESTRUCTURADO
# Para integración con sistemas de monitoreo
# -----------------------------------------------------------------------------
log_backup_result() {
    local status="$1"
    local backup_file="$2"
    local mode="$3"

    local result_entry
    result_entry=$(cat <<-EOF
{
  "timestamp": "$(date -u +%Y-%m-%dT%H:%M:%SZ)",
  "event": "backup_${status}",
  "mode": "${mode}",
  "database": "${POSTGRES_DB}",
  "file": "$(basename ${backup_file})",
  "file_size_bytes": $(stat -c%s "${backup_file}" 2>/dev/null || echo 0),
  "host": "$(hostname)"
}
EOF
)
    echo "${result_entry}" >> "${BACKUP_ROOT}/backup-results.jsonl"
}

# -----------------------------------------------------------------------------
# EJECUCIÓN SEGÚN EL MODO
# -----------------------------------------------------------------------------

log_info "======================================================"
log_info "Iniciando backup modo: ${MODE}"
log_info "======================================================"

check_prerequisites

case "${MODE}" in
    hourly)
        BACKUP_DIR_TARGET="${BACKUP_ROOT}/hourly"
        BACKUP_FILE=$(perform_backup "${BACKUP_DIR_TARGET}" "hourly")
        cleanup_old_backups "${BACKUP_DIR_TARGET}" "${RETENTION_HOURLY}" "hourly_*.dump"
        log_success "Backup HOURLY completado: $(basename ${BACKUP_FILE})"
        log_backup_result "success" "${BACKUP_FILE}" "hourly"
        ;;

    daily)
        BACKUP_DIR_TARGET="${BACKUP_ROOT}/daily"
        BACKUP_FILE=$(perform_backup "${BACKUP_DIR_TARGET}" "daily")
        cleanup_old_backups "${BACKUP_DIR_TARGET}" "${RETENTION_DAILY}" "daily_*.dump"
        log_success "Backup DAILY completado: $(basename ${BACKUP_FILE})"
        log_backup_result "success" "${BACKUP_FILE}" "daily"
        ;;

    weekly)
        BACKUP_DIR_TARGET="${BACKUP_ROOT}/weekly"
        BACKUP_FILE=$(perform_backup "${BACKUP_DIR_TARGET}" "weekly")
        cleanup_old_backups "${BACKUP_DIR_TARGET}" "${RETENTION_WEEKLY}" "weekly_*.dump"
        log_success "Backup WEEKLY completado: $(basename ${BACKUP_FILE})"
        log_backup_result "success" "${BACKUP_FILE}" "weekly"
        ;;

    pre-deploy)
        # Backup especial antes de deploy — no tiene retención automática
        # El nombre incluye la versión del deploy para facilitar rollback
        BACKUP_DIR_TARGET="${BACKUP_ROOT}/pre-deploy"
        BACKUP_FILE=$(perform_backup "${BACKUP_DIR_TARGET}" "pre-deploy_v${DEPLOY_VERSION}")

        # Para pre-deploy, solo retener los últimos 10
        cleanup_old_backups "${BACKUP_DIR_TARGET}" 10 "pre-deploy_*.dump"

        log_success "Backup PRE-DEPLOY completado: $(basename ${BACKUP_FILE})"
        log_success "IMPORTANTE: Para rollback usar: bash scripts/restore-db.sh ${BACKUP_FILE}"
        log_backup_result "success" "${BACKUP_FILE}" "pre-deploy"

        # Exportar el path para uso por el script de deploy
        echo "BACKUP_FILE=${BACKUP_FILE}" > /tmp/last_predeploy_backup.env
        ;;

    *)
        log_error "Modo desconocido: ${MODE}"
        log_error "Modos válidos: hourly | daily | weekly | pre-deploy [version]"
        exit 1
        ;;
esac

log_info "======================================================"
log_info "Proceso de backup finalizado exitosamente"
log_info "======================================================"
