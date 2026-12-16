#!/usr/bin/env bash
# kode-dot macOS preflight - READ ONLY: installs nothing, changes nothing.
# Run on the Mac:  bash kode-dot-macos-preflight.sh
# Exit code: 0 when every required check passes, 1 otherwise.

set -u

PASS=0
FAIL=0
WARN=0

ok()   { printf '  \033[32mOK\033[0m   %s\n' "$1"; PASS=$((PASS+1)); }
bad()  { printf '  \033[31mFALTA\033[0m %s\n' "$1"; FAIL=$((FAIL+1)); }
warn() { printf '  \033[33mAVISO\033[0m %s\n' "$1"; WARN=$((WARN+1)); }
section() { printf '\n== %s ==\n' "$1"; }

section "Sistema"
if [ "$(uname -s)" != "Darwin" ]; then
  bad "Esto no es macOS ($(uname -s)). Ejecútalo en el Mac."
else
  ok "macOS $(sw_vers -productVersion 2>/dev/null || echo '?')"
fi
ARCH="$(uname -m)"
case "$ARCH" in
  arm64) ok "Apple Silicon (arm64)" ;;
  x86_64) warn "Intel (x86_64): kode-emu está hecho para Apple Silicon; puede no funcionar" ;;
  *) warn "Arquitectura desconocida: $ARCH" ;;
esac

DISK_GB=$(df -k / 2>/dev/null | awk 'NR==2 {printf "%.1f", $4/1048576}')
if [ -n "${DISK_GB:-}" ]; then
  awk -v g="$DISK_GB" 'BEGIN{exit !(g>=12)}' \
    && ok "Disco libre: ${DISK_GB} GB" \
    || warn "Disco libre: ${DISK_GB} GB (recomendado ≥12 GB para ESP-IDF + Rust + kode-emu + builds)"
fi
RAM_GB=$(sysctl -n hw.memsize 2>/dev/null | awk '{printf "%.0f", $1/1073741824}')
[ -n "${RAM_GB:-}" ] && {
  [ "$RAM_GB" -ge 8 ] && ok "RAM: ${RAM_GB} GB" || warn "RAM: ${RAM_GB} GB (8 GB es el mínimo cómodo para kode-emu)"
}

section "Herramientas base"
if xcode-select -p >/dev/null 2>&1; then
  ok "Xcode Command Line Tools: $(xcode-select -p)"
else
  bad "Xcode Command Line Tools: instala con 'xcode-select --install'"
fi

if command -v brew >/dev/null 2>&1; then
  ok "Homebrew: $(brew --version | head -1)"
  HAVE_BREW=1
else
  bad "Homebrew: https://brew.sh"
  HAVE_BREW=0
fi

for t in git cmake ninja python3; do
  if command -v "$t" >/dev/null 2>&1; then
    case "$t" in
      python3) v=$("$t" --version 2>&1) ;;
      *) v=$("$t" --version 2>&1 | head -1) ;;
    esac
    ok "$t: $v"
  else
    bad "$t no encontrado"
  fi
done

if command -v python3 >/dev/null 2>&1; then
  python3 - <<'PY' && ok "Python en el rango 3.10-3.14" || bad "Python fuera del rango 3.10-3.14"
import sys
raise SystemExit(0 if (3,10) <= sys.version_info[:2] <= (3,14) else 1)
PY
fi

section "Dependencias de ESP-IDF (Homebrew)"
if [ "$HAVE_BREW" = "1" ]; then
  for pkg in libgcrypt glib pixman sdl2 libslirp dfu-util cmake python; do
    if brew list --versions "$pkg" >/dev/null 2>&1; then
      ok "brew: $pkg $(brew list --versions "$pkg" | awk '{print $2}')"
    else
      bad "brew: $pkg no instalado"
    fi
  done
else
  warn "Sin Homebrew no se pueden comprobar los paquetes"
fi

section "ESP-IDF"
if [ -n "${IDF_PATH:-}" ] && [ -d "${IDF_PATH:-}" ]; then
  ok "IDF_PATH=$IDF_PATH"
else
  bad "IDF_PATH vacío (ESP-IDF no activado en esta terminal o no instalado)"
fi
if command -v idf.py >/dev/null 2>&1; then
  V=$(idf.py --version 2>/dev/null | head -1)
  ok "idf.py: $V"
  case "$V" in
    *v6.1*) ok "Versión 6.1.x correcta" ;;
    *) bad "Se requiere ESP-IDF v6.1; encontrado: $V" ;;
  esac
else
  bad "idf.py no encontrado"
fi
if [ -d "$HOME/.espressif" ]; then
  ok "$HOME/.espressif existe"
  printf '       scripts de activación:\n'
  ls "$HOME"/.espressif/tools/activate_idf_*.sh 2>/dev/null | sed 's/^/         /' || warn "no hay activate_idf_*.sh"
else
  bad "$HOME/.espressif no existe (EIM no ha instalado ESP-IDF)"
fi

section "Rust (para kode-emu)"
if command -v rustc >/dev/null 2>&1; then
  ok "rustc: $(rustc --version)"
  command -v cargo >/dev/null 2>&1 && ok "cargo: $(cargo --version)" || bad "cargo no encontrado"
else
  bad "Rust no instalado (https://rustup.rs)"
fi

section "Navegador para la ventana de kode-emu"
if [ -d "/Applications/Google Chrome.app" ]; then
  ok "Google Chrome instalado"
elif [ -d "/Applications/Microsoft Edge.app" ]; then
  ok "Microsoft Edge instalado"
else
  ok "kode-emu v0.5.0 usará el navegador predeterminado"
fi

section "Kode Dot por USB"
USB=$(ls /dev/cu.usbmodem* 2>/dev/null | head -1 || true)
if [ -n "$USB" ]; then
  ok "Puerto serie: $USB"
else
  warn "Sin /dev/cu.usbmodem* (normal si la Dot no está conectada o el cable solo carga)"
fi

section "kode-emu"
if command -v kode-emu >/dev/null 2>&1; then
  ok "kode-emu: $(kode-emu --version 2>/dev/null | head -1 || echo 'instalado')"
else
  warn "kode-emu no instalado (opcional hasta que quieras ejecutar sin placa)"
fi

printf '\n== Resumen ==\n'
printf '  OK: %d   Faltan: %d   Avisos: %d\n' "$PASS" "$FAIL" "$WARN"
if [ "$FAIL" -eq 0 ]; then
  printf '\nTodo lo necesario está presente. Siguiente paso: compilar la plantilla.\n'
  exit 0
fi
printf '\nFaltan dependencias. Instálalas y vuelve a ejecutar este script.\n'
exit 1
