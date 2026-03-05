#!/usr/bin/env bash
# =============================================================================
# Bariatric Platform — Arranque Backend (Spring Boot 3 / Java 21)
#
# Uso:
#   ./start_backend.sh            → corre en foreground (logs en terminal)
#   ./start_backend.sh --bg       → corre en background (logs en /tmp/bariatric_backend.log)
#   ./start_backend.sh --logs     → solo hace tail de logs existentes
# =============================================================================

set -euo pipefail

# ── Colores ────────────────────────────────────────────────────────────────
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'
CYAN='\033[0;36m'; BOLD='\033[1m'; RESET='\033[0m'

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKEND_DIR="$PROJECT_ROOT/backend"
ENV_FILE="$PROJECT_ROOT/infrastructure/.env"
LOG_FILE="/tmp/bariatric_backend.log"
MODE="${1:-}"

# ── Modo --logs ────────────────────────────────────────────────────────────
if [[ "$MODE" == "--logs" ]]; then
  if [[ ! -f "$LOG_FILE" ]]; then
    echo -e "${RED}No hay archivo de log en $LOG_FILE${RESET}"
    exit 1
  fi
  echo -e "${CYAN}=== Logs del backend (Ctrl+C para salir) ===${RESET}"
  tail -f "$LOG_FILE"
  exit 0
fi

# ── Header ─────────────────────────────────────────────────────────────────
echo -e ""
echo -e "${BOLD}${CYAN}╔══════════════════════════════════════════════════╗${RESET}"
echo -e "${BOLD}${CYAN}║   🏥  Bariatric Platform — Backend (DEV)         ║${RESET}"
echo -e "${BOLD}${CYAN}╚══════════════════════════════════════════════════╝${RESET}"
echo -e ""

# ── Verificar precondiciones ───────────────────────────────────────────────
echo -e "${YELLOW}▶ Verificando precondiciones...${RESET}"

if [[ ! -f "$ENV_FILE" ]]; then
  echo -e "${RED}✗ No se encontró $ENV_FILE${RESET}"
  exit 1
fi
echo -e "  ${GREEN}✓${RESET} .env encontrado"

if [[ ! -d "$BACKEND_DIR" ]]; then
  echo -e "${RED}✗ Directorio backend no encontrado: $BACKEND_DIR${RESET}"
  exit 1
fi
echo -e "  ${GREEN}✓${RESET} Directorio backend OK"

# Verificar que el pom.xml existe
if [[ ! -f "$BACKEND_DIR/pom.xml" ]]; then
  echo -e "${RED}✗ pom.xml no encontrado en $BACKEND_DIR${RESET}"
  exit 1
fi
echo -e "  ${GREEN}✓${RESET} pom.xml encontrado"

# ── Verificar Docker (postgres + redis) ───────────────────────────────────
echo ""
echo -e "${YELLOW}▶ Verificando servicios Docker...${RESET}"

PG_OK=false
REDIS_OK=false

if docker ps --format '{{.Names}}' 2>/dev/null | grep -q "bariatric-postgres-primary"; then
  echo -e "  ${GREEN}✓${RESET} PostgreSQL: bariatric-postgres-primary corriendo"
  PG_OK=true
else
  echo -e "  ${RED}✗ PostgreSQL no encontrado${RESET} — arranca con: cd infrastructure && docker compose up -d postgres-primary"
fi

if docker ps --format '{{.Names}}' 2>/dev/null | grep -q "redis"; then
  echo -e "  ${GREEN}✓${RESET} Redis corriendo"
  REDIS_OK=true
else
  echo -e "  ${YELLOW}⚠${RESET}  Redis no detectado — puede fallar la conexión"
fi

if docker ps --format '{{.Names}}' 2>/dev/null | grep -q "bariatric-ollama"; then
  echo -e "  ${GREEN}✓${RESET} Ollama corriendo (IA habilitada)"
else
  echo -e "  ${YELLOW}⚠${RESET}  Ollama no detectado — IA deshabilitada automáticamente"
fi

if [[ "$PG_OK" == "false" ]]; then
  echo ""
  echo -e "${RED}✗ PostgreSQL es requerido. ¿Continuar de todas formas? (s/N)${RESET}"
  read -r confirm
  [[ "$confirm" =~ ^[sS]$ ]] || exit 1
fi

# ── Cargar variables de entorno ────────────────────────────────────────────
echo ""
echo -e "${YELLOW}▶ Cargando variables de entorno...${RESET}"
set -a
# shellcheck source=/dev/null
source "$ENV_FILE"
set +a

export DATABASE_URL="jdbc:postgresql://localhost:5435/bariatric_db"
export DATABASE_USER="bariatric_app"
export DATABASE_PASSWORD="dev_app_pass_2026"
export REDIS_HOST="localhost"
export REDIS_PORT="6382"
export OLLAMA_ENABLED="true"
export OLLAMA_URL="http://localhost:11434"

echo -e "  DB      : ${CYAN}$DATABASE_URL${RESET}"
echo -e "  Usuario : ${CYAN}$DATABASE_USER${RESET}"
echo -e "  Redis   : ${CYAN}$REDIS_HOST:$REDIS_PORT${RESET}"
echo -e "  Ollama  : ${CYAN}$OLLAMA_URL${RESET} (enabled=${CYAN}$OLLAMA_ENABLED${RESET})"

# ── Arrancar ───────────────────────────────────────────────────────────────
echo ""
cd "$BACKEND_DIR"

if [[ "$MODE" == "--bg" ]]; then
  echo -e "${YELLOW}▶ Arrancando en background...${RESET}"
  mvn spring-boot:run -DskipTests > "$LOG_FILE" 2>&1 &
  BACKEND_PID=$!
  echo -e ""
  echo -e "  ${GREEN}✓ Backend arrancado${RESET}"
  echo -e "  PID  : ${CYAN}$BACKEND_PID${RESET}"
  echo -e "  Logs : ${CYAN}tail -f $LOG_FILE${RESET}"
  echo -e "  Stop : ${CYAN}kill $BACKEND_PID${RESET}"
  echo -e ""
  echo -e "Esperando a que Spring Boot levante..."
  sleep 5
  if kill -0 "$BACKEND_PID" 2>/dev/null; then
    echo -e "${GREEN}✓ Proceso activo (PID $BACKEND_PID)${RESET}"
    echo "$BACKEND_PID" > /tmp/bariatric_backend.pid
  else
    echo -e "${RED}✗ El proceso terminó inesperadamente — revisa: tail -50 $LOG_FILE${RESET}"
    exit 1
  fi
else
  echo -e "${YELLOW}▶ Arrancando en foreground (Ctrl+C para detener)...${RESET}"
  echo -e "${CYAN}──────────────────────────────────────────────────${RESET}"
  echo ""
  mvn spring-boot:run -DskipTests
fi
