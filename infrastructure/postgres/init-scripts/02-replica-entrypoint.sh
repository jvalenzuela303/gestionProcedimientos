#!/bin/bash
# =============================================================================
# PostgreSQL Replica - Entrypoint Personalizado
# Plataforma Bariátrica
# =============================================================================
# FLUJO DE EJECUCIÓN:
#   1. Espera que postgres-primary esté disponible y aceptando conexiones
#   2. Si PGDATA está vacío: ejecuta pg_basebackup para clonar el primary
#   3. Crea standby.signal (PG12+: reemplaza recovery.conf)
#   4. Escribe primary_conninfo en postgresql.auto.conf
#   5. Inicia PostgreSQL en modo hot standby
# =============================================================================
# VARIABLES DE ENTORNO REQUERIDAS:
#   POSTGRES_REPLICATION_USER    - Usuario con privilegio REPLICATION
#   POSTGRES_REPLICATION_PASSWORD - Contraseña del usuario de replicación
#   POSTGRES_PRIMARY_HOST        - Hostname del primary (ej: postgres-primary)
#   POSTGRES_PRIMARY_PORT        - Puerto del primary (por defecto: 5432)
#   PGDATA                       - Directorio de datos PostgreSQL
# =============================================================================

set -euo pipefail

# Función de logging con timestamp y nivel
log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] [REPLICA] [$1] ${*:2}"
}

log "INFO" "=== Iniciando entrypoint de réplica PostgreSQL ==="

# -----------------------------------------------------------------------------
# VALIDAR VARIABLES DE ENTORNO OBLIGATORIAS
# -----------------------------------------------------------------------------
: "${POSTGRES_REPLICATION_USER:?ERROR: POSTGRES_REPLICATION_USER no está definida}"
: "${POSTGRES_REPLICATION_PASSWORD:?ERROR: POSTGRES_REPLICATION_PASSWORD no está definida}"
: "${POSTGRES_PRIMARY_HOST:?ERROR: POSTGRES_PRIMARY_HOST no está definida}"
: "${POSTGRES_PRIMARY_PORT:=5432}"
: "${PGDATA:=/var/lib/postgresql/data/pgdata}"
: "${POSTGRES_USER:=postgres}"

log "INFO" "Primary: ${POSTGRES_PRIMARY_HOST}:${POSTGRES_PRIMARY_PORT}"
log "INFO" "PGDATA:  ${PGDATA}"

# -----------------------------------------------------------------------------
# PASO 1: ESPERAR QUE EL PRIMARY ESTÉ DISPONIBLE
# Retry con backoff: intenta cada 3 segundos, máximo 5 minutos (100 intentos)
# Esta espera es necesaria porque el primary puede tardar en inicializar.
# -----------------------------------------------------------------------------
log "INFO" "Esperando a que postgres-primary esté disponible..."

MAX_RETRIES=100
RETRY_INTERVAL=3
RETRY_COUNT=0

until pg_isready \
    --host="${POSTGRES_PRIMARY_HOST}" \
    --port="${POSTGRES_PRIMARY_PORT}" \
    --username="${POSTGRES_USER}" \
    --timeout=5 \
    --quiet; do

    RETRY_COUNT=$((RETRY_COUNT + 1))

    if [ "${RETRY_COUNT}" -ge "${MAX_RETRIES}" ]; then
        log "ERROR" "Timeout esperando al primary después de $((MAX_RETRIES * RETRY_INTERVAL)) segundos."
        log "ERROR" "Verifique que postgres-primary está corriendo y accesible desde esta red."
        exit 1
    fi

    log "INFO" "Primary no disponible aún (intento ${RETRY_COUNT}/${MAX_RETRIES}). Reintentando en ${RETRY_INTERVAL}s..."
    sleep "${RETRY_INTERVAL}"
done

log "INFO" "postgres-primary está disponible y aceptando conexiones."

# Espera adicional para que el script 01-init-db.sh termine de ejecutarse
# El primary puede estar listo para conexiones pero aún ejecutando init scripts
log "INFO" "Esperando 5 segundos adicionales para que el primary complete la inicialización..."
sleep 5

# -----------------------------------------------------------------------------
# PASO 2: VERIFICAR SI PGDATA ESTÁ VACÍO (primer arranque vs. reinicio)
# Si PGDATA ya tiene datos, PostgreSQL se reinicia normalmente en modo standby.
# Si PGDATA está vacío, se necesita pg_basebackup para clonar el primary.
# -----------------------------------------------------------------------------

# El directorio de datos puede existir pero estar vacío (bind-mount vacío)
PGDATA_EMPTY=false
if [ ! -f "${PGDATA}/PG_VERSION" ]; then
    PGDATA_EMPTY=true
fi

if [ "${PGDATA_EMPTY}" = true ]; then
    log "INFO" "PGDATA está vacío. Ejecutando pg_basebackup para clonar el primary..."

    # Crear directorio PGDATA si no existe
    mkdir -p "${PGDATA}"
    chmod 700 "${PGDATA}"

    # -------------------------------------------------------------------------
    # pg_basebackup: clona la BD completa del primary
    # Opciones:
    #   -h: host del primary
    #   -p: puerto del primary
    #   -U: usuario de replicación
    #   -D: directorio destino (PGDATA de la réplica)
    #   -P: mostrar progreso
    #   -Xs: incluir WAL generado durante el backup (stream)
    #      Alternativa: -Xf (fetch, menos confiable para BDs activas)
    #   -R: crear postgresql.auto.conf con primary_conninfo (PG12+)
    #      IMPORTANTE: -R escribe primary_conninfo automáticamente
    #   --checkpoint=fast: forzar checkpoint en el primary para inicio rápido
    # -------------------------------------------------------------------------
    log "INFO" "Iniciando pg_basebackup (esto puede tardar varios minutos para BDs grandes)..."

    PGPASSWORD="${POSTGRES_REPLICATION_PASSWORD}" pg_basebackup \
        --host="${POSTGRES_PRIMARY_HOST}" \
        --port="${POSTGRES_PRIMARY_PORT}" \
        --username="${POSTGRES_REPLICATION_USER}" \
        --pgdata="${PGDATA}" \
        --wal-method=stream \
        --write-recovery-conf \
        --checkpoint=fast \
        --progress \
        --verbose \
        --no-password

    if [ $? -ne 0 ]; then
        log "ERROR" "pg_basebackup falló. Revisar la conectividad con el primary y las credenciales."
        log "ERROR" "Verificar:"
        log "ERROR" "  1. pg_hba.conf en primary permite replicación desde esta IP"
        log "ERROR" "  2. Usuario ${POSTGRES_REPLICATION_USER} tiene privilegio REPLICATION"
        log "ERROR" "  3. max_wal_senders en primary > número de réplicas actuales"
        exit 1
    fi

    log "INFO" "pg_basebackup completado exitosamente."

    # -------------------------------------------------------------------------
    # PASO 3: ACTUALIZAR primary_conninfo con contraseña
    # pg_basebackup -R crea postgresql.auto.conf con primary_conninfo básico
    # pero sin la contraseña (por seguridad). La agregamos aquí.
    # -------------------------------------------------------------------------
    log "INFO" "Configurando primary_conninfo en postgresql.auto.conf..."

    # Construir primary_conninfo completo
    PRIMARY_CONNINFO="host=${POSTGRES_PRIMARY_HOST} port=${POSTGRES_PRIMARY_PORT} user=${POSTGRES_REPLICATION_USER} password=${POSTGRES_REPLICATION_PASSWORD} application_name=bariatric-replica connect_timeout=10"

    # Escribir en postgresql.auto.conf (tiene precedencia sobre postgresql.conf)
    # Usar printf para manejar correctamente caracteres especiales en la contraseña
    cat >> "${PGDATA}/postgresql.auto.conf" <<-EOF

# Configuración de replicación agregada por el entrypoint de réplica
# $(date '+%Y-%m-%d %H:%M:%S')
primary_conninfo = '${PRIMARY_CONNINFO}'
primary_slot_name = 'bariatric_replica_slot'
recovery_target_timeline = 'latest'
EOF

    log "INFO" "primary_conninfo configurado."

    # -------------------------------------------------------------------------
    # PASO 4: CREAR standby.signal
    # En PostgreSQL 12+, la presencia de standby.signal en PGDATA indica
    # que el servidor debe arrancar en modo standby (hot standby).
    # Reemplaza el antiguo recovery.conf.
    # -------------------------------------------------------------------------
    if [ ! -f "${PGDATA}/standby.signal" ]; then
        touch "${PGDATA}/standby.signal"
        log "INFO" "Archivo standby.signal creado. PostgreSQL arrancará en modo hot standby."
    fi

    # -------------------------------------------------------------------------
    # PASO 5: COPIAR CONFIGURACIÓN PERSONALIZADA DE RÉPLICA
    # pg_basebackup copia postgresql.conf del primary.
    # Lo sobreescribimos con nuestra configuración específica de réplica
    # que tiene hot_standby=on y parámetros ajustados.
    # -------------------------------------------------------------------------
    if [ -f "/etc/postgresql/postgresql-replica.conf" ]; then
        log "INFO" "Copiando configuración personalizada de réplica..."
        cp /etc/postgresql/postgresql-replica.conf "${PGDATA}/postgresql.conf"
        log "INFO" "postgresql.conf de réplica aplicado."
    fi

    # Ajustar permisos del directorio de datos
    chmod -R 700 "${PGDATA}"
    chown -R postgres:postgres "${PGDATA}" 2>/dev/null || true

    log "INFO" "Inicialización de réplica completada exitosamente."

else
    log "INFO" "PGDATA ya contiene datos (PG_VERSION encontrado). Modo: reinicio de réplica existente."

    # En reinicio, solo verificar que standby.signal existe
    if [ ! -f "${PGDATA}/standby.signal" ]; then
        log "WARN" "standby.signal no encontrado en reinicio. Creando..."
        touch "${PGDATA}/standby.signal"
    fi

    log "INFO" "Réplica existente detectada. Iniciando en modo standby..."
fi

# -----------------------------------------------------------------------------
# PASO 6: INICIAR POSTGRESQL EN MODO STANDBY
# Usamos el entrypoint original de la imagen postgres para iniciar correctamente.
# El entrypoint de la imagen maneja: inicialización de locale, umask, etc.
# -----------------------------------------------------------------------------
log "INFO" "Iniciando PostgreSQL en modo hot standby..."
log "INFO" "PGDATA: ${PGDATA}"
log "INFO" "standby.signal: $(ls -la ${PGDATA}/standby.signal 2>/dev/null || echo 'NO ENCONTRADO')"

# Ejecutar el entrypoint original de la imagen postgres con la configuración de réplica
exec docker-entrypoint.sh postgres \
    -c config_file=/etc/postgresql/postgresql-replica.conf \
    -c hba_file=/etc/postgresql/pg_hba.conf
