#!/bin/bash
# =============================================================================
# PostgreSQL Primary - Script de Inicialización
# Plataforma Bariátrica
# Se ejecuta SOLO en el primer arranque cuando PGDATA está vacío.
# Docker entrypoint ejecuta scripts en /docker-entrypoint-initdb.d/ en orden.
# =============================================================================
# PRECONDICIÓN: El servidor PostgreSQL ya está corriendo cuando este script
# se ejecuta (el entrypoint de la imagen postgres lo inicia primero).
# POSTCONDICIÓN:
#   - Base de datos bariatric_db creada
#   - Usuario bariatric_repl creado con privilegio REPLICATION
#   - Usuario bariatric_app creado con privilegios mínimos
#   - Extensiones habilitadas: uuid-ossp, pg_stat_statements, pg_trgm
# =============================================================================

set -euo pipefail

# Función de logging con timestamp
log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] [INIT] $*"
}

log "=== Iniciando script de inicialización de la base de datos bariátrica ==="

# Verificar que las variables obligatorias estén definidas
# El proceso falla rápido si alguna variable falta (principio fail-fast)
: "${POSTGRES_DB:?ERROR: POSTGRES_DB no está definida}"
: "${POSTGRES_APP_USER:?ERROR: POSTGRES_APP_USER no está definida}"
: "${POSTGRES_APP_PASSWORD:?ERROR: POSTGRES_APP_PASSWORD no está definida}"
: "${POSTGRES_REPLICATION_USER:?ERROR: POSTGRES_REPLICATION_USER no está definida}"
: "${POSTGRES_REPLICATION_PASSWORD:?ERROR: POSTGRES_REPLICATION_PASSWORD no está definida}"
: "${POSTGRES_USER:?ERROR: POSTGRES_USER (admin) no está definida}"

log "Variables de entorno verificadas correctamente."

# -----------------------------------------------------------------------------
# 1. CREAR USUARIO DE REPLICACIÓN
# Este usuario solo tiene el privilegio REPLICATION y LOGIN.
# No puede acceder a ninguna base de datos ni ejecutar queries.
# Se usa exclusivamente para streaming replication y pg_basebackup.
# -----------------------------------------------------------------------------
log "Creando usuario de replicación: ${POSTGRES_REPLICATION_USER}"

psql -v ON_ERROR_STOP=1 --username "${POSTGRES_USER}" --dbname postgres <<-EOSQL
    -- Verificar si el usuario ya existe antes de crearlo (idempotencia)
    DO \$\$
    BEGIN
        IF NOT EXISTS (
            SELECT FROM pg_catalog.pg_roles
            WHERE rolname = '${POSTGRES_REPLICATION_USER}'
        ) THEN
            CREATE ROLE "${POSTGRES_REPLICATION_USER}"
                WITH REPLICATION LOGIN PASSWORD '${POSTGRES_REPLICATION_PASSWORD}';
            RAISE NOTICE 'Usuario de replicación % creado exitosamente.', '${POSTGRES_REPLICATION_USER}';
        ELSE
            RAISE NOTICE 'Usuario de replicación % ya existe, omitiendo creación.', '${POSTGRES_REPLICATION_USER}';
        END IF;
    END
    \$\$;
EOSQL

log "Usuario de replicación configurado."

# -----------------------------------------------------------------------------
# 2. CREAR BASE DE DATOS PRINCIPAL
# La base de datos bariatric_db se crea con el admin como owner.
# El usuario de app recibirá permisos en el siguiente paso.
# -----------------------------------------------------------------------------
log "Creando base de datos: ${POSTGRES_DB}"

psql -v ON_ERROR_STOP=1 --username "${POSTGRES_USER}" --dbname postgres <<-EOSQL
    -- Verificar si la BD ya existe (idempotencia)
    SELECT 'CREATE DATABASE "${POSTGRES_DB}"
        WITH OWNER "${POSTGRES_USER}"
        ENCODING UTF8
        LC_COLLATE = '"'"'es_MX.UTF-8'"'"'
        LC_CTYPE = '"'"'es_MX.UTF-8'"'"'
        TEMPLATE template0'
    WHERE NOT EXISTS (
        SELECT FROM pg_database WHERE datname = '${POSTGRES_DB}'
    )\gexec
EOSQL

# Si LC_COLLATE es_MX.UTF-8 no está disponible, usar la alternativa
# Intentar con es_MX.UTF-8, si falla usar en_US.utf8
psql -v ON_ERROR_STOP=1 --username "${POSTGRES_USER}" --dbname postgres <<-EOSQL
    DO \$\$
    BEGIN
        IF NOT EXISTS (SELECT FROM pg_database WHERE datname = '${POSTGRES_DB}') THEN
            -- Fallback: crear con encoding UTF8 estándar si el locale específico no está disponible
            CREATE DATABASE "${POSTGRES_DB}"
                WITH OWNER "${POSTGRES_USER}"
                ENCODING 'UTF8'
                TEMPLATE template0;
            RAISE NOTICE 'Base de datos ${POSTGRES_DB} creada con encoding UTF8.';
        ELSE
            RAISE NOTICE 'Base de datos ${POSTGRES_DB} ya existe, omitiendo creación.';
        END IF;
    END
    \$\$;
EOSQL

log "Base de datos ${POSTGRES_DB} configurada."

# -----------------------------------------------------------------------------
# 3. CREAR USUARIO DE APLICACIÓN (MÍNIMO PRIVILEGIO)
# bariatric_app: puede hacer SELECT, INSERT, UPDATE, DELETE en bariatric_db
# NO puede: DROP TABLE, CREATE TABLE, GRANT, acceder a otras BDs
# Esta separación evita que un SQL injection destruya el esquema.
# -----------------------------------------------------------------------------
log "Creando usuario de aplicación: ${POSTGRES_APP_USER}"

psql -v ON_ERROR_STOP=1 --username "${POSTGRES_USER}" --dbname postgres <<-EOSQL
    DO \$\$
    BEGIN
        IF NOT EXISTS (
            SELECT FROM pg_catalog.pg_roles
            WHERE rolname = '${POSTGRES_APP_USER}'
        ) THEN
            CREATE ROLE "${POSTGRES_APP_USER}"
                WITH LOGIN PASSWORD '${POSTGRES_APP_PASSWORD}'
                NOSUPERUSER
                NOCREATEDB
                NOCREATEROLE
                NOREPLICATION;
            RAISE NOTICE 'Usuario de aplicación % creado.', '${POSTGRES_APP_USER}';
        ELSE
            -- Actualizar contraseña si el usuario ya existe (para rotación de credenciales)
            ALTER ROLE "${POSTGRES_APP_USER}" WITH PASSWORD '${POSTGRES_APP_PASSWORD}';
            RAISE NOTICE 'Usuario de aplicación % ya existe, contraseña actualizada.', '${POSTGRES_APP_USER}';
        END IF;
    END
    \$\$;
EOSQL

log "Configurando permisos del usuario de aplicación en ${POSTGRES_DB}..."

psql -v ON_ERROR_STOP=1 --username "${POSTGRES_USER}" --dbname "${POSTGRES_DB}" <<-EOSQL
    -- Revocar permisos por defecto en public schema (reducir superficie de ataque)
    REVOKE ALL ON SCHEMA public FROM PUBLIC;

    -- Otorgar acceso al schema public solo al usuario de app y al admin
    GRANT USAGE ON SCHEMA public TO "${POSTGRES_APP_USER}";
    GRANT CREATE ON SCHEMA public TO "${POSTGRES_USER}";

    -- Permisos DML en tablas actuales
    GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO "${POSTGRES_APP_USER}";

    -- Permisos en secuencias (necesario para columnas SERIAL/BIGSERIAL/IDENTITY)
    GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO "${POSTGRES_APP_USER}";

    -- Permisos por defecto para tablas y secuencias FUTURAS
    -- Importante: el admin crea tablas (via Liquibase/Flyway), el app las usa
    ALTER DEFAULT PRIVILEGES FOR ROLE "${POSTGRES_USER}" IN SCHEMA public
        GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO "${POSTGRES_APP_USER}";

    ALTER DEFAULT PRIVILEGES FOR ROLE "${POSTGRES_USER}" IN SCHEMA public
        GRANT USAGE, SELECT ON SEQUENCES TO "${POSTGRES_APP_USER}";
EOSQL

log "Permisos del usuario de aplicación configurados."

# -----------------------------------------------------------------------------
# 4. CREAR USUARIO PARA PROMETHEUS POSTGRES-EXPORTER (solo lectura)
# Acceso a vistas del sistema para métricas de monitoreo
# -----------------------------------------------------------------------------
log "Creando usuario para postgres-exporter de Prometheus..."

psql -v ON_ERROR_STOP=1 --username "${POSTGRES_USER}" --dbname postgres <<-EOSQL
    DO \$\$
    BEGIN
        IF NOT EXISTS (
            SELECT FROM pg_catalog.pg_roles
            WHERE rolname = 'postgres_exporter'
        ) THEN
            CREATE ROLE postgres_exporter
                WITH LOGIN PASSWORD 'exporter_readonly_pass_CAMBIAR'
                NOSUPERUSER
                NOCREATEDB
                NOCREATEROLE
                NOREPLICATION;
            RAISE NOTICE 'Usuario postgres_exporter creado.';
        END IF;
    END
    \$\$;

    -- Permisos necesarios para pg_stat_statements y vistas del sistema
    GRANT pg_monitor TO postgres_exporter;
    GRANT SELECT ON pg_stat_replication TO postgres_exporter;
EOSQL

log "Usuario postgres_exporter configurado."

# -----------------------------------------------------------------------------
# 5. HABILITAR EXTENSIONES POSTGRESQL
# Ejecutado en la base de datos bariatric_db
# -----------------------------------------------------------------------------
log "Habilitando extensiones PostgreSQL en ${POSTGRES_DB}..."

psql -v ON_ERROR_STOP=1 --username "${POSTGRES_USER}" --dbname "${POSTGRES_DB}" <<-EOSQL
    -- uuid-ossp: generación de UUIDs v1-v4
    -- Usada para PKs de pacientes, procedimientos y registros clínicos
    -- Evita colisiones en inserciones concurrentes sin secuencia central
    CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

    -- pg_stat_statements: registro de estadísticas de queries
    -- Necesario para el exporter de Prometheus y análisis de rendimiento
    -- Requiere shared_preload_libraries = 'pg_stat_statements' en postgresql.conf
    CREATE EXTENSION IF NOT EXISTS pg_stat_statements;

    -- pg_trgm: índices trigram para búsqueda de texto parcial/fuzzy
    -- Usado para búsqueda de pacientes por nombre parcial (LIKE '%García%')
    -- Ejemplo: CREATE INDEX idx_patients_name_trgm ON patients USING gin (name gin_trgm_ops);
    CREATE EXTENSION IF NOT EXISTS pg_trgm;

    -- Verificar extensiones instaladas
    SELECT name, default_version, installed_version, comment
    FROM pg_available_extensions
    WHERE name IN ('uuid-ossp', 'pg_stat_statements', 'pg_trgm')
    ORDER BY name;
EOSQL

log "Extensiones habilitadas exitosamente."

# -----------------------------------------------------------------------------
# 6. CONFIGURAR PARÁMETROS DE REPLICACIÓN EN RUNTIME
# pg_hba.conf ya está configurado para aceptar conexiones de replicación.
# Aquí verificamos que la configuración de WAL esté activa.
# -----------------------------------------------------------------------------
log "Verificando configuración de replicación..."

psql -v ON_ERROR_STOP=1 --username "${POSTGRES_USER}" --dbname postgres <<-EOSQL
    -- Mostrar configuración actual de replicación para verificación en logs
    SELECT name, setting, unit, context
    FROM pg_settings
    WHERE name IN (
        'wal_level',
        'max_wal_senders',
        'wal_keep_size',
        'archive_mode',
        'archive_command',
        'max_connections'
    )
    ORDER BY name;
EOSQL

# -----------------------------------------------------------------------------
# 7. CREAR SLOT DE REPLICACIÓN (opcional pero recomendado para HA)
# Garantiza que el WAL se retiene hasta que la réplica lo consuma.
# ADVERTENCIA: Si la réplica cae por tiempo indefinido, puede llenar el disco.
# Monitorear pg_replication_slots en el dashboard de Grafana.
# -----------------------------------------------------------------------------
log "Creando slot de replicación para la réplica..."

psql -v ON_ERROR_STOP=1 --username "${POSTGRES_USER}" --dbname postgres <<-EOSQL
    DO \$\$
    BEGIN
        IF NOT EXISTS (
            SELECT FROM pg_replication_slots
            WHERE slot_name = 'bariatric_replica_slot'
        ) THEN
            PERFORM pg_create_physical_replication_slot('bariatric_replica_slot');
            RAISE NOTICE 'Slot de replicación bariatric_replica_slot creado.';
        ELSE
            RAISE NOTICE 'Slot de replicación bariatric_replica_slot ya existe.';
        END IF;
    END
    \$\$;
EOSQL

log "=== Inicialización completada exitosamente ==="
log "  Base de datos: ${POSTGRES_DB}"
log "  Usuario app:   ${POSTGRES_APP_USER}"
log "  Usuario repl:  ${POSTGRES_REPLICATION_USER}"
log "  Extensiones:   uuid-ossp, pg_stat_statements, pg_trgm"
log "==================================================================="
