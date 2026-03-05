#!/usr/bin/env bash
# =============================================================================
# Bariatric Platform — Arranque Frontend (Flutter 3 / Android)
#
# Uso:
#   ./start_frontend.sh            → emulador API34_Dev + flutter run
#   ./start_frontend.sh --no-emu   → flutter run sin arrancar emulador
#   ./start_frontend.sh --device   → elige dispositivo interactivamente
#   ./start_frontend.sh --analyze  → solo flutter analyze (no corre la app)
# =============================================================================

set -euo pipefail

# ── Colores ────────────────────────────────────────────────────────────────
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'
CYAN='\033[0;36m'; BOLD='\033[1m'; RESET='\033[0m'

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MOBILE_DIR="$PROJECT_ROOT/mobile"
AVD_NAME="API34_Dev"
EMULATOR_BIN="/home/jvalenzuela/Desarollo/Android/Sdk/emulator/emulator"
MODE="${1:-}"

# ── Header ─────────────────────────────────────────────────────────────────
echo -e ""
echo -e "${BOLD}${CYAN}╔══════════════════════════════════════════════════╗${RESET}"
echo -e "${BOLD}${CYAN}║   📱  Bariatric Platform — Frontend (Flutter)    ║${RESET}"
echo -e "${BOLD}${CYAN}╚══════════════════════════════════════════════════╝${RESET}"
echo -e ""

# ── Verificar precondiciones ───────────────────────────────────────────────
echo -e "${YELLOW}▶ Verificando precondiciones...${RESET}"

if [[ ! -d "$MOBILE_DIR" ]]; then
  echo -e "${RED}✗ Directorio mobile no encontrado: $MOBILE_DIR${RESET}"
  exit 1
fi
echo -e "  ${GREEN}✓${RESET} Directorio mobile OK"

if ! command -v flutter &>/dev/null; then
  echo -e "${RED}✗ flutter no encontrado en PATH${RESET}"
  exit 1
fi
FLUTTER_VER=$(flutter --version 2>&1 | head -1)
echo -e "  ${GREEN}✓${RESET} $FLUTTER_VER"

# ── Modo --analyze ─────────────────────────────────────────────────────────
if [[ "$MODE" == "--analyze" ]]; then
  echo ""
  echo -e "${YELLOW}▶ Ejecutando flutter analyze...${RESET}"
  cd "$MOBILE_DIR"
  flutter analyze
  exit 0
fi

# ── Modo --device (selección interactiva) ──────────────────────────────────
if [[ "$MODE" == "--device" ]]; then
  echo ""
  echo -e "${YELLOW}▶ Dispositivos disponibles:${RESET}"
  flutter devices
  echo ""
  echo -e "${CYAN}Selecciona un device ID para correr la app:${RESET}"
  read -r DEVICE_ID
  echo ""
  echo -e "${YELLOW}▶ Corriendo en $DEVICE_ID...${RESET}"
  cd "$MOBILE_DIR"
  flutter run -d "$DEVICE_ID"
  exit 0
fi

# ── Verificar / arrancar emulador ──────────────────────────────────────────
if [[ "$MODE" != "--no-emu" ]]; then
  echo ""
  echo -e "${YELLOW}▶ Verificando emulador $AVD_NAME...${RESET}"

  # Verificar si ya hay un emulador Android corriendo
  RUNNING_EMULATOR=$(adb devices 2>/dev/null | grep "emulator" | grep "device" | awk '{print $1}' | head -1)

  if [[ -n "$RUNNING_EMULATOR" ]]; then
    echo -e "  ${GREEN}✓${RESET} Emulador ya activo: ${CYAN}$RUNNING_EMULATOR${RESET}"
  else
    echo -e "  ${YELLOW}⚡${RESET} No hay emulador activo — arrancando ${CYAN}$AVD_NAME${RESET}..."

    if [[ ! -f "$EMULATOR_BIN" ]]; then
      echo -e "  ${RED}✗ No se encontró el binario: $EMULATOR_BIN${RESET}"
      echo -e "  Intenta con --no-emu y conecta un dispositivo físico."
      exit 1
    fi

    # Arrancar emulador en background
    "$EMULATOR_BIN" -avd "$AVD_NAME" -gpu auto -no-snapshot-load > /tmp/bariatric_emulator.log 2>&1 &
    EMU_PID=$!
    echo -e "  Emulador PID: ${CYAN}$EMU_PID${RESET}"

    echo -e "  Esperando a que el emulador esté listo"
    printf "  "
    TIMEOUT=90
    ELAPSED=0
    while true; do
      sleep 3
      ELAPSED=$((ELAPSED + 3))
      READY=$(adb devices 2>/dev/null | grep "emulator" | grep "device" | awk '{print $1}' | head -1)
      if [[ -n "$READY" ]]; then
        # Esperar a que boot_completed esté en 1
        BOOT=$(adb -s "$READY" shell getprop sys.boot_completed 2>/dev/null | tr -d '[:space:]')
        if [[ "$BOOT" == "1" ]]; then
          echo ""
          echo -e "  ${GREEN}✓${RESET} Emulador listo: ${CYAN}$READY${RESET} (${ELAPSED}s)"
          break
        fi
      fi
      printf "."
      if [[ $ELAPSED -ge $TIMEOUT ]]; then
        echo ""
        echo -e "  ${YELLOW}⚠${RESET}  Timeout esperando emulador — continuando de todas formas..."
        break
      fi
    done
  fi
fi

# ── Instalar dependencias si es necesario ──────────────────────────────────
echo ""
echo -e "${YELLOW}▶ Verificando dependencias Flutter...${RESET}"
cd "$MOBILE_DIR"

# Solo corre pub get si pubspec.lock no está actualizado
if [[ ! -f ".dart_tool/package_config.json" ]] || \
   [[ "pubspec.yaml" -nt ".dart_tool/package_config.json" ]]; then
  echo -e "  Ejecutando flutter pub get..."
  flutter pub get
else
  echo -e "  ${GREEN}✓${RESET} Dependencias al día"
fi

# ── Correr la app ──────────────────────────────────────────────────────────
echo ""
echo -e "${YELLOW}▶ Iniciando app (Ctrl+C para detener)...${RESET}"
echo -e "${CYAN}──────────────────────────────────────────────────${RESET}"
echo -e "  ${BOLD}Atajos útiles durante flutter run:${RESET}"
echo -e "  ${CYAN}r${RESET} — hot reload   ${CYAN}R${RESET} — hot restart"
echo -e "  ${CYAN}d${RESET} — detach       ${CYAN}q${RESET} — quit"
echo -e "${CYAN}──────────────────────────────────────────────────${RESET}"
echo ""

flutter run
