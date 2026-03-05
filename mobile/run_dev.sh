#!/bin/bash
# =============================================================================
# run_dev.sh — Lanza Flutter en modo desarrollo leyendo infrastructure/.env
#
# Uso:
#   ./run_dev.sh                     # usa el emulador por defecto
#   ./run_dev.sh -d chrome           # web
#   ./run_dev.sh -d <device-id>      # dispositivo específico
#
# Para listar dispositivos: flutter devices
# =============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="$SCRIPT_DIR/../infrastructure/.env"

if [[ ! -f "$ENV_FILE" ]]; then
  echo "ERROR: no se encontró $ENV_FILE"
  exit 1
fi

# Carga variables sin exportarlas al entorno del shell padre
set -a
# shellcheck disable=SC1090
source "$ENV_FILE"
set +a

MOCK_MODE="${MOCK_MODE:-false}"
MOCK_EMAIL="${MOCK_EMAIL:-dr.garcia@bariatricscl.com}"
MOCK_PASSWORD="${MOCK_PASSWORD:-Test1234!}"
API_BASE_URL="${API_BASE_URL:-http://10.0.2.2:8080/api/v1}"

echo "============================================"
echo "  Bariatric Platform — Flutter Dev"
echo "  MOCK_MODE  : $MOCK_MODE"
echo "  MOCK_EMAIL : $MOCK_EMAIL"
echo "  API_URL    : $API_BASE_URL"
echo "============================================"

flutter run \
  --dart-define=MOCK_MODE="$MOCK_MODE" \
  --dart-define=MOCK_EMAIL="$MOCK_EMAIL" \
  --dart-define=MOCK_PASSWORD="$MOCK_PASSWORD" \
  --dart-define=API_BASE_URL="$API_BASE_URL" \
  "$@"
