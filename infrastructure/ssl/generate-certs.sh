#!/bin/bash
# =============================================================================
# Script de Generación de Certificados SSL/TLS
# Plataforma Bariátrica
# =============================================================================
# MODOS DE USO:
#
# 1. DESARROLLO (self-signed, genera CA propia):
#    bash ssl/generate-certs.sh --mode dev --domain localhost
#
# 2. STAGING/QA (self-signed con dominio real):
#    bash ssl/generate-certs.sh --mode staging --domain bariatric.ejemplo.com
#
# 3. PRODUCCIÓN (Let's Encrypt via certbot):
#    Ver instrucciones en la sección PRODUCCIÓN al final de este script
#    bash ssl/generate-certs.sh --mode production --domain bariatric.ejemplo.com --email admin@ejemplo.com
#
# SALIDA:
#   ssl/certs/ca.crt          - Certificado de la CA (dev/staging)
#   ssl/certs/ca.key          - Clave privada de la CA (dev/staging)
#   ssl/certs/server.crt      - Certificado del servidor
#   ssl/certs/server.key      - Clave privada del servidor
# =============================================================================

set -euo pipefail

# -----------------------------------------------------------------------------
# CONFIGURACIÓN POR DEFECTO
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CERTS_DIR="${SCRIPT_DIR}/certs"
MODE="dev"
DOMAIN="localhost"
EMAIL=""
COUNTRY="MX"
STATE="CDMX"
CITY="Ciudad de Mexico"
ORG="Plataforma Bariatrica"
OU="DevOps"
VALIDITY_CA=3650     # 10 años para la CA
VALIDITY_SERVER=365  # 1 año para el certificado del servidor

# -----------------------------------------------------------------------------
# PARSEO DE ARGUMENTOS
# -----------------------------------------------------------------------------
while [[ $# -gt 0 ]]; do
    case $1 in
        --mode)
            MODE="$2"
            shift 2
            ;;
        --domain)
            DOMAIN="$2"
            shift 2
            ;;
        --email)
            EMAIL="$2"
            shift 2
            ;;
        --validity-days)
            VALIDITY_SERVER="$2"
            shift 2
            ;;
        --help|-h)
            echo "Uso: $0 [--mode dev|staging|production] [--domain DOMINIO] [--email EMAIL]"
            exit 0
            ;;
        *)
            echo "Argumento desconocido: $1"
            exit 1
            ;;
    esac
done

# Logging
log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] [SSL] $*"
}

log "=== Generador de Certificados SSL/TLS - Plataforma Bariátrica ==="
log "Modo:   ${MODE}"
log "Dominio: ${DOMAIN}"

# -----------------------------------------------------------------------------
# VERIFICAR DEPENDENCIAS
# -----------------------------------------------------------------------------
if ! command -v openssl &>/dev/null; then
    log "ERROR: openssl no está instalado."
    log "Instalar con: sudo apt-get install -y openssl"
    exit 1
fi

log "OpenSSL version: $(openssl version)"

# Crear directorio de certificados
mkdir -p "${CERTS_DIR}"

# -----------------------------------------------------------------------------
# FUNCIÓN: Generar certificados self-signed (dev y staging)
# Proceso:
#   1. Generar CA (Certificate Authority) propia
#   2. Generar clave privada del servidor
#   3. Generar CSR (Certificate Signing Request) del servidor
#   4. Firmar el CSR con nuestra CA
# -----------------------------------------------------------------------------
generate_self_signed() {
    local mode="$1"
    log "Generando certificados self-signed para modo: ${mode}"

    # -------------------------------------------------------------------------
    # PASO 1: GENERAR CA (Certificate Authority)
    # La CA firma el certificado del servidor, permitiendo que navegadores
    # (configurados para confiar en esta CA) acepten el certificado.
    # -------------------------------------------------------------------------
    log "Paso 1/4: Generando clave privada de la CA..."

    openssl genrsa \
        -out "${CERTS_DIR}/ca.key" \
        4096

    # Ajustar permisos — clave privada solo legible por el propietario
    chmod 600 "${CERTS_DIR}/ca.key"

    log "Paso 2/4: Generando certificado de la CA..."

    openssl req \
        -new \
        -x509 \
        -days "${VALIDITY_CA}" \
        -key "${CERTS_DIR}/ca.key" \
        -out "${CERTS_DIR}/ca.crt" \
        -subj "/C=${COUNTRY}/ST=${STATE}/L=${CITY}/O=${ORG}/OU=${OU}-CA/CN=${ORG} Root CA"

    chmod 644 "${CERTS_DIR}/ca.crt"
    log "CA generada: ${CERTS_DIR}/ca.crt"

    # -------------------------------------------------------------------------
    # PASO 2: GENERAR CLAVE PRIVADA DEL SERVIDOR
    # Usamos EC (Elliptic Curve) P-384 en lugar de RSA para TLS 1.3
    # EC ofrece mejor rendimiento y menor tamaño de clave con igual seguridad
    # -------------------------------------------------------------------------
    log "Paso 3/4: Generando clave privada del servidor (EC P-384)..."

    openssl ecparam \
        -name secp384r1 \
        -genkey \
        -noout \
        -out "${CERTS_DIR}/server.key"

    # CRÍTICO: 600 — solo lectura para el propietario (nginx corre como root o usuario nginx)
    chmod 600 "${CERTS_DIR}/server.key"

    # -------------------------------------------------------------------------
    # PASO 3: GENERAR CSR Y CERTIFICADO DEL SERVIDOR
    # Incluir Subject Alternative Names (SAN) para compatibilidad con navegadores modernos
    # Chrome y Firefox requieren SAN — el Common Name solo no es suficiente
    # -------------------------------------------------------------------------
    log "Paso 4/4: Generando CSR y certificado del servidor..."

    # Archivo de extensiones para el certificado (SANs y Key Usage)
    cat > /tmp/server-ext.cnf <<-EOF
[req]
req_extensions = v3_req
distinguished_name = req_distinguished_name
prompt = no

[req_distinguished_name]
C  = ${COUNTRY}
ST = ${STATE}
L  = ${CITY}
O  = ${ORG}
OU = ${OU}
CN = ${DOMAIN}

[v3_req]
subjectAltName = @alt_names
keyUsage = critical, digitalSignature, keyEncipherment
extendedKeyUsage = serverAuth
basicConstraints = CA:FALSE

[alt_names]
DNS.1 = ${DOMAIN}
DNS.2 = www.${DOMAIN}
DNS.3 = localhost
DNS.4 = bariatric-api
IP.1  = 127.0.0.1
IP.2  = ::1
EOF

    # Generar CSR
    openssl req \
        -new \
        -key "${CERTS_DIR}/server.key" \
        -out /tmp/server.csr \
        -config /tmp/server-ext.cnf

    # Firmar el CSR con nuestra CA
    openssl x509 \
        -req \
        -days "${VALIDITY_SERVER}" \
        -in /tmp/server.csr \
        -CA "${CERTS_DIR}/ca.crt" \
        -CAkey "${CERTS_DIR}/ca.key" \
        -CAcreateserial \
        -out "${CERTS_DIR}/server.crt" \
        -extensions v3_req \
        -extfile /tmp/server-ext.cnf

    chmod 644 "${CERTS_DIR}/server.crt"

    # Limpiar archivos temporales
    rm -f /tmp/server.csr /tmp/server-ext.cnf

    # -------------------------------------------------------------------------
    # VERIFICACIÓN
    # -------------------------------------------------------------------------
    log "=== Verificación del certificado generado ==="
    openssl x509 -in "${CERTS_DIR}/server.crt" -text -noout | grep -E "(Subject:|Issuer:|Not Before:|Not After:|DNS:|IP Address:)"

    log ""
    log "=== Verificar cadena de confianza ==="
    openssl verify -CAfile "${CERTS_DIR}/ca.crt" "${CERTS_DIR}/server.crt"

    log ""
    log "Certificados generados exitosamente:"
    log "  CA:          ${CERTS_DIR}/ca.crt"
    log "  CA Key:      ${CERTS_DIR}/ca.key (600 - solo propietario)"
    log "  Servidor:    ${CERTS_DIR}/server.crt"
    log "  Servidor Key: ${CERTS_DIR}/server.key (600 - solo propietario)"
    log ""

    if [ "${mode}" = "dev" ]; then
        log "=== INSTRUCCIONES PARA DESARROLLO ==="
        log "Para que tu navegador confíe en el certificado self-signed:"
        log ""
        log "Chrome/Chromium (Linux):"
        log "  certutil -d sql:\$HOME/.pki/nssdb -A -t 'C,,' -n 'Bariatrica CA' -i ${CERTS_DIR}/ca.crt"
        log ""
        log "Firefox:"
        log "  Abrir: about:preferences#privacy -> Certificados -> Ver certificados"
        log "  Importar: ${CERTS_DIR}/ca.crt como Autoridad de Certificación"
        log ""
        log "Sistema operativo (Ubuntu):"
        log "  sudo cp ${CERTS_DIR}/ca.crt /usr/local/share/ca-certificates/bariatrica-ca.crt"
        log "  sudo update-ca-certificates"
    fi
}

# -----------------------------------------------------------------------------
# FUNCIÓN: Configurar Let's Encrypt para producción
# Requiere: certbot instalado, puerto 80 accesible desde Internet, DNS configurado
# -----------------------------------------------------------------------------
setup_letsencrypt() {
    log "=== CONFIGURACIÓN LET'S ENCRYPT PARA PRODUCCIÓN ==="

    if [ -z "${EMAIL}" ]; then
        log "ERROR: Se requiere --email para el modo production"
        log "Uso: $0 --mode production --domain ${DOMAIN} --email admin@ejemplo.com"
        exit 1
    fi

    log "Dominio:  ${DOMAIN}"
    log "Email:    ${EMAIL}"
    log ""

    # Verificar que certbot está instalado
    if ! command -v certbot &>/dev/null; then
        log "ERROR: certbot no está instalado."
        log ""
        log "Instalar certbot en Ubuntu 22.04:"
        log "  sudo apt-get update"
        log "  sudo apt-get install -y certbot"
        log ""
        log "O usando snap (recomendado por EFF):"
        log "  sudo snap install --classic certbot"
        log "  sudo ln -s /snap/bin/certbot /usr/bin/certbot"
        exit 1
    fi

    log "OPCIÓN 1: Certbot standalone (nginx debe estar detenido)"
    log "  sudo systemctl stop nginx  # o docker compose stop nginx"
    log "  sudo certbot certonly \\"
    log "    --standalone \\"
    log "    --email ${EMAIL} \\"
    log "    --agree-tos \\"
    log "    --no-eff-email \\"
    log "    -d ${DOMAIN} \\"
    log "    -d www.${DOMAIN}"
    log ""
    log "OPCIÓN 2: Certbot webroot (nginx sigue corriendo)"
    log "  sudo certbot certonly \\"
    log "    --webroot \\"
    log "    --webroot-path=/var/www/certbot \\"
    log "    --email ${EMAIL} \\"
    log "    --agree-tos \\"
    log "    --no-eff-email \\"
    log "    -d ${DOMAIN}"
    log ""
    log "DESPUÉS DE OBTENER EL CERTIFICADO:"
    log "Los certificados quedan en:"
    log "  /etc/letsencrypt/live/${DOMAIN}/fullchain.pem  → server.crt"
    log "  /etc/letsencrypt/live/${DOMAIN}/privkey.pem    → server.key"
    log ""
    log "Actualizar docker-compose.yml para montar:"
    log "  - /etc/letsencrypt/live/${DOMAIN}/fullchain.pem:/etc/nginx/ssl/server.crt:ro"
    log "  - /etc/letsencrypt/live/${DOMAIN}/privkey.pem:/etc/nginx/ssl/server.key:ro"
    log ""
    log "RENOVACIÓN AUTOMÁTICA (agregar a crontab):"
    log "  sudo crontab -e"
    log "  # Renovar certificados a las 2am, dos veces al mes"
    log "  0 2 */15 * * certbot renew --quiet && docker compose -f /opt/bariatric/infrastructure/docker-compose.yml exec nginx nginx -s reload"
    log ""
    log "VERIFICAR RENOVACIÓN:"
    log "  sudo certbot renew --dry-run"

    # Si se ejecuta en modo interactivo, preguntar si continuar
    read -r -p "¿Desea ejecutar certbot standalone ahora? [s/N] " response
    if [[ "$response" =~ ^[Ss]$ ]]; then
        log "Ejecutando certbot..."
        sudo certbot certonly \
            --standalone \
            --email "${EMAIL}" \
            --agree-tos \
            --no-eff-email \
            -d "${DOMAIN}"

        # Copiar certificados al directorio esperado por nginx
        log "Copiando certificados al directorio de nginx..."
        sudo cp "/etc/letsencrypt/live/${DOMAIN}/fullchain.pem" "${CERTS_DIR}/server.crt"
        sudo cp "/etc/letsencrypt/live/${DOMAIN}/privkey.pem" "${CERTS_DIR}/server.key"
        sudo chmod 600 "${CERTS_DIR}/server.key"
        sudo chmod 644 "${CERTS_DIR}/server.crt"
        log "Certificados copiados exitosamente."
    else
        log "Certbot no ejecutado. Siga las instrucciones manuales arriba."
    fi
}

# -----------------------------------------------------------------------------
# EJECUCIÓN SEGÚN EL MODO
# -----------------------------------------------------------------------------
case "${MODE}" in
    dev)
        log "Modo DESARROLLO: generando CA self-signed y certificado del servidor"
        generate_self_signed "dev"
        ;;
    staging)
        log "Modo STAGING: generando certificado self-signed con dominio real"
        generate_self_signed "staging"
        ;;
    production)
        log "Modo PRODUCCIÓN: configurando Let's Encrypt"
        setup_letsencrypt
        ;;
    *)
        log "ERROR: Modo desconocido: ${MODE}"
        log "Modos válidos: dev | staging | production"
        exit 1
        ;;
esac

log "=== Script completado ==="
