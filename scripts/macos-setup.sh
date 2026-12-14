#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# kode-dot macOS setup
#
# Installs, on an Apple Silicon Mac:
#   - Xcode Command Line Tools (if missing)
#   - Homebrew (if missing) and ESP-IDF v6.1 macOS prerequisites
#   - ESP-IDF v6.1.1 through Espressif's EIM
#   - Rust stable + kode-emu (optional, to run apps without the board)
#   - Kode's app template, and builds it once
#
# It never flashes a board, never erases flash, and never edits an existing
# project. Every step asks first unless --yes is given.
#
# Usage:
#   bash kode-dot-macos-setup.sh [options]
#
# Options:
#   --yes            non-interactive (accept the prompts)
#   --skip-emu       do not install Rust or kode-emu
#   --skip-build     stop after the toolchain, do not clone/build the app
#   --workspace DIR  where to put kode-emu and the app (default ~/kode-dot)
#   -h, --help       show this help
# ---------------------------------------------------------------------------

set -euo pipefail

SCRIPT_VERSION="1.0.0"
IDF_VERSION="v6.1.1"
WORKSPACE="${KODE_WORKSPACE:-$HOME/kode-dot}"
EMU_DIR="$WORKSPACE/kode-emu"
APP_DIR="$WORKSPACE/my_app"
LOG="$WORKSPACE/setup.log"
ASSUME_YES=0
SKIP_EMU=0
SKIP_BUILD=0

# ---- output ---------------------------------------------------------------

if [ -t 1 ]; then
  C_RESET=$'\033[0m'; C_GREEN=$'\033[32m'; C_RED=$'\033[31m'
  C_YELLOW=$'\033[33m'; C_BLUE=$'\033[34m'; C_BOLD=$'\033[1m'
else
  C_RESET=''; C_GREEN=''; C_RED=''; C_YELLOW=''; C_BLUE=''; C_BOLD=''
fi

step() { printf '\n%s==> %s%s\n' "$C_BLUE$C_BOLD" "$1" "$C_RESET"; }
ok()   { printf '  %sOK%s   %s\n' "$C_GREEN" "$C_RESET" "$1"; }
warn() { printf '  %sAVISO%s %s\n' "$C_YELLOW" "$C_RESET" "$1"; }
die()  { printf '\n%sERROR%s %s\n' "$C_RED" "$C_RESET" "$1" >&2; exit 1; }

confirm() {
  [ "$ASSUME_YES" -eq 1 ] && return 0
  printf '  %s?%s %s [s/N] ' "$C_YELLOW" "$C_RESET" "$1"
  read -r answer || return 1
  case "$answer" in
    s|S|si|Si|sI|SI|sí|Sí|SÍ|y|Y|yes|YES) return 0 ;;
    *) return 1 ;;
  esac
}

usage() {
  cat <<'EOF'
kode-dot macOS setup - instala el entorno para crear apps de la Kode Dot.

Uso:
  bash kode-dot-macos-setup.sh [opciones]

Opciones:
  --yes            no preguntar (acepta todas las instalaciones)
  --skip-emu       no instalar Rust ni kode-emu
  --skip-build     parar tras el toolchain; no clonar/compilar la app
  --workspace DIR  dónde poner kode-emu y la app (por defecto ~/kode-dot)
  -h, --help       mostrar esta ayuda

El script no flashea ninguna placa ni borra flash.
EOF
  exit 0
}

while [ $# -gt 0 ]; do
  case "$1" in
    --yes|-y) ASSUME_YES=1 ;;
    --skip-emu) SKIP_EMU=1 ;;
    --skip-build) SKIP_BUILD=1 ;;
    --workspace=*) WORKSPACE="${1#*=}"; EMU_DIR="$WORKSPACE/kode-emu"; APP_DIR="$WORKSPACE/my_app"; LOG="$WORKSPACE/setup.log" ;;
    --workspace)
      shift
      [ $# -gt 0 ] || die "--workspace necesita un directorio"
      WORKSPACE="$1"; EMU_DIR="$WORKSPACE/kode-emu"; APP_DIR="$WORKSPACE/my_app"; LOG="$WORKSPACE/setup.log"
      ;;
    -h|--help) usage ;;
    *) die "Opción desconocida: $1 (usa --help)" ;;
  esac
  shift
done

[ "$(uname -s)" = "Darwin" ] || die "Este script es solo para macOS. Detectado: $(uname -s). Ejecútalo en el Mac."

mkdir -p "$WORKSPACE" 2>/dev/null || die "No puedo crear $WORKSPACE"
touch "$LOG" 2>/dev/null || die "No puedo escribir $LOG"
exec > >(tee -a "$LOG") 2>&1

rc=0
trap 'rc=$?; printf "\n%sERROR%s código %s. Log: %s\n" "$C_RED" "$C_RESET" "$rc" "$LOG" >&2' ERR

printf '%s\n' "kode-dot macOS setup v$SCRIPT_VERSION"
printf '%s\n' "Workspace: $WORKSPACE"
printf '%s\n' "Log:       $LOG"

# ---- 1. macOS and machine -------------------------------------------------

step "1/9  Sistema"
[ "$(uname -s)" = "Darwin" ] || die "Este script es solo para macOS. Detectado: $(uname -s)."
ok "macOS $(sw_vers -productVersion 2>/dev/null || echo '?')"
ARCH="$(uname -m)"
if [ "$ARCH" = "arm64" ]; then
  ok "Apple Silicon (arm64)"
else
  warn "Arquitectura $ARCH: kode-emu está pensado para Apple Silicon."
  if [ "$SKIP_EMU" -eq 0 ]; then
    warn "Se omitirá kode-emu; podrás compilar y flashear, no emular."
    SKIP_EMU=1
  fi
fi

FREE_GB=$(df -k / 2>/dev/null | awk 'NR==2 {printf "%.1f", $4/1048576}')
if [ -n "${FREE_GB:-}" ]; then
  awk -v g="$FREE_GB" 'BEGIN{exit !(g>=10)}' \
    || die "Solo ${FREE_GB} GB libres. Hacen falta ~10 GB como mínimo; 15 GB es lo recomendado."
  awk -v g="$FREE_GB" 'BEGIN{exit !(g>=15)}' \
    || warn "Quedan ${FREE_GB} GB. Cabe, pero 15 GB o más evita quedarte sin espacio."
  ok "Disco libre: ${FREE_GB} GB"
fi

RAM_GB=$(sysctl -n hw.memsize 2>/dev/null | awk '{printf "%.0f", $1/1073741824}')
if [ -n "${RAM_GB:-}" ]; then
  if [ "$RAM_GB" -lt 8 ]; then
    warn "RAM: ${RAM_GB} GB. kode-emu y los builds van justos con menos de 8 GB."
  else
    ok "RAM: ${RAM_GB} GB"
  fi
fi

# Put Homebrew's paths first on Apple Silicon and Intel.
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"

# ---- 2. Xcode Command Line Tools -----------------------------------------

step "2/9  Xcode Command Line Tools"
if xcode-select -p >/dev/null 2>&1; then
  ok "Instaladas: $(xcode-select -p)"
else
  confirm "¿Instalar las Command Line Tools? macOS abrirá un diálogo." || die "Sin ellas no se puede compilar."
  xcode-select --install >/dev/null 2>&1 || true
  printf '  Completa el diálogo de macOS. Esperando hasta 15 minutos'
  n=0
  while ! xcode-select -p >/dev/null 2>&1; do
    n=$((n+1)); [ "$n" -gt 90 ] && die "Las Command Line Tools no aparecieron. Instálalas y vuelve a ejecutar."
    sleep 10; printf '.'
  done
  printf '\n'
  ok "Command Line Tools instaladas"
fi

# ---- 3. Homebrew ----------------------------------------------------------

step "3/9  Homebrew"
if command -v brew >/dev/null 2>&1; then
  ok "Homebrew: $(brew --version | head -1)"
else
  confirm "¿Instalar Homebrew? Pedirá tu contraseña de administrador." || die "Homebrew es necesario para los prerrequisitos."
  NONINTERACTIVE=1 /bin/bash -c \
    "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)" \
    || die "La instalación de Homebrew falló. Instálalo desde https://brew.sh y reintenta."
  if [ -x /opt/homebrew/bin/brew ]; then
    eval "$(/opt/homebrew/bin/brew shellenv)"
  elif [ -x /usr/local/bin/brew ]; then
    eval "$(/usr/local/bin/brew shellenv)"
  fi
  command -v brew >/dev/null 2>&1 || die "Homebrew se instaló pero no está en PATH. Abre una terminal nueva y reintenta."
  ok "Homebrew instalado"
fi

# ---- 4. ESP-IDF prerequisites --------------------------------------------

step "4/9  Prerrequisitos de ESP-IDF v6.1"
PKGS="libgcrypt glib pixman sdl2 libslirp dfu-util cmake python ninja ccache"
confirm "¿Instalar/actualizar $PKGS con Homebrew?" || die "Sin estos paquetes ESP-IDF no se instala."
export HOMEBREW_NO_AUTO_UPDATE=1
for pkg in $PKGS; do
  if brew list --versions "$pkg" >/dev/null 2>&1; then
    ok "$pkg $(brew list --versions "$pkg" | awk '{print $2}')"
  else
    printf '  Instalando %s...\n' "$pkg"
    brew install "$pkg" || die "No se pudo instalar $pkg"
    ok "$pkg instalado"
  fi
done

if ! python3 -c 'import sys; raise SystemExit(0 if (3,10) <= sys.version_info[:2] <= (3,14) else 1)' 2>/dev/null; then
  die "python3 es $(python3 --version 2>&1), fuera del rango 3.10-3.14 que espera ESP-IDF 6.1. Ajusta PATH (Homebrew primero) o instala una versión válida."
fi
ok "Python: $(python3 --version 2>&1)"

# ---- 5. ESP-IDF 6.1.1 through EIM ----------------------------------------

step "5/9  ESP-IDF $IDF_VERSION"

# Find an activation script first: ESP-IDF may already be installed.
find_activation() {
  ACT=""
  for f in "$HOME"/.espressif/tools/activate_idf_6.1*.sh; do
    if [ -f "$f" ]; then ACT="$f"; return 0; fi
  done
  for f in "$HOME"/esp/esp-idf/export.sh "$HOME"/esp/*/export.sh; do
    if [ -f "$f" ]; then ACT="$f"; return 0; fi
  done
  ACT=$(find "$HOME" -maxdepth 6 \( -name 'activate_idf_6.1*.sh' -o -name 'export.sh' \) 2>/dev/null | head -1 || true)
  [ -n "$ACT" ]
}

HAVE_IDF=0
if command -v idf.py >/dev/null 2>&1; then
  IDF_OUT=$(idf.py --version 2>&1 | head -1 || true)
  case "$IDF_OUT" in
    *v6.1*) HAVE_IDF=1; ok "ESP-IDF ya activo: $IDF_OUT" ;;
    *) warn "Hay un ESP-IDF activo pero no es 6.1: $IDF_OUT" ;;
  esac
fi

ACT=""
if [ "$HAVE_IDF" -eq 0 ] && find_activation; then
  printf '  Activando: %s\n' "$ACT"
  set +u
  # shellcheck disable=SC1090
  . "$ACT"
  set -u
  IDF_OUT=$(idf.py --version 2>&1 | head -1 || true)
  case "$IDF_OUT" in
    *v6.1*) HAVE_IDF=1; ok "ESP-IDF activo: $IDF_OUT" ;;
    *) warn "Ese ESP-IDF no es 6.1: $IDF_OUT" ;;
  esac
fi

if [ "$HAVE_IDF" -eq 0 ]; then
  if command -v eim >/dev/null 2>&1; then
    ok "EIM: $(eim --version 2>/dev/null | head -1 || echo 'instalado')"
  else
    confirm "¿Instalar el ESP-IDF Installation Manager (CLI)?" || die "EIM es la vía oficial para instalar ESP-IDF."
    brew tap espressif/eim || die "No se pudo añadir el tap de Espressif"
    brew install eim || die "No se pudo instalar eim"
    ok "EIM instalado"
  fi
  confirm "¿Instalar ESP-IDF $IDF_VERSION con EIM? Descarga varios GB." || die "ESP-IDF es obligatorio."
  printf '  eim install -i %s (puede tardar 10-20 minutos)\n' "$IDF_VERSION"
  eim install -i "$IDF_VERSION" || die "EIM falló. Prueba 'eim install -i $IDF_VERSION' a mano y revisa el log."
  find_activation || die "EIM terminó pero no encuentro el script de activación. Búscalo con: find ~ -name 'activate_idf_6.1*.sh'"
  printf '  Activando: %s\n' "$ACT"
  set +u
  # shellcheck disable=SC1090
  . "$ACT"
  set -u
  IDF_OUT=$(idf.py --version 2>&1 | head -1 || true)
  case "$IDF_OUT" in
    *v6.1*) HAVE_IDF=1; ok "ESP-IDF activo: $IDF_OUT" ;;
    *) die "idf.py responde '$IDF_OUT'; se requiere 6.1.x. Revisa la instalación de EIM." ;;
  esac
fi

# ---- 6. Rust and kode-emu ------------------------------------------------

step "6/9  Rust y kode-emu"
if [ "$SKIP_EMU" -eq 0 ]; then
  if command -v cargo >/dev/null 2>&1; then
    ok "Rust: $(rustc --version 2>/dev/null || echo '?')"
  else
    confirm "¿Instalar Rust stable con rustup?" || { warn "Se omite kode-emu"; SKIP_EMU=1; }
    if [ "$SKIP_EMU" -eq 0 ]; then
      brew install rustup || die "No se pudo instalar rustup"
      rustup-init -y --profile minimal --default-toolchain stable || die "rustup-init falló"
      # shellcheck disable=SC1090
      if [ -f "$HOME/.cargo/env" ]; then . "$HOME/.cargo/env"; fi
      ok "Rust: $(rustc --version 2>&1)"
    fi
  fi
fi

if [ "$SKIP_EMU" -eq 0 ]; then
  if [ -d "$EMU_DIR/.git" ]; then
    ok "kode-emu ya clonado en $EMU_DIR"
    git -C "$EMU_DIR" pull --ff-only >/dev/null 2>&1 || warn "No se pudo actualizar kode-emu; se usa lo que hay."
  else
    confirm "¿Clonar kode-emu en $EMU_DIR?" || { warn "Se omite kode-emu"; SKIP_EMU=1; }
    if [ "$SKIP_EMU" -eq 0 ]; then
      git clone https://github.com/kodediy/kode-emu.git "$EMU_DIR" || die "No se pudo clonar kode-emu"
      ok "kode-emu clonado"
    fi
  fi
fi

if [ "$SKIP_EMU" -eq 0 ]; then
  printf '  Compilando kode-emu (Rust, release)...\n'
  ( cd "$EMU_DIR" && cargo build --release ) || die "La compilación de kode-emu falló. Revisa $LOG"
  mkdir -p "$HOME/.local/bin"
  ln -sf "$EMU_DIR/target/release/kode-emu" "$HOME/.local/bin/kode-emu"
  if ! grep -q 'HOME/.local/bin' "$HOME/.zshrc" 2>/dev/null; then
    printf '\nexport PATH="$HOME/.local/bin:$PATH"\n' >> "$HOME/.zshrc"
    ok "Añadido ~/.local/bin a ~/.zshrc"
  fi
  ok "kode-emu: $("$HOME/.local/bin/kode-emu" --version 2>/dev/null | head -1 || echo 'instalado')"
fi

# ---- 7. Browser for kode-emu ---------------------------------------------

step "7/9  Navegador para la ventana"
if [ "$SKIP_EMU" -eq 0 ]; then
  if [ -d "/Applications/Google Chrome.app" ]; then
    ok "Google Chrome"
  elif [ -d "/Applications/Microsoft Edge.app" ]; then
    ok "Microsoft Edge"
  else
    warn "kode-emu necesita Chrome o Edge para la ventana. Instala uno antes de 'kode-emu run'."
  fi
else
  warn "kode-emu omitido; no hace falta navegador para compilar."
fi

# ---- 8. App template ------------------------------------------------------

step "8/9  Plantilla de app"
if [ "$SKIP_BUILD" -eq 1 ]; then
  warn "Build omitido por --skip-build"
else
  if [ -d "$APP_DIR/.git" ]; then
    ok "Plantilla ya presente en $APP_DIR"
  elif [ -e "$APP_DIR" ]; then
    die "$APP_DIR existe y no es un repo git. Muévelo o usa --workspace."
  else
    git clone https://github.com/kodediy/kode-app-template.git "$APP_DIR" \
      || die "No se pudo clonar la plantilla"
    ok "Plantilla clonada en $APP_DIR"
  fi

  # ---- 9. First build -----------------------------------------------------
  step "9/9  Primer build"
  printf '  idf.py build en %s (la primera vez descarga el SDK)\n' "$APP_DIR"
  ( cd "$APP_DIR" && idf.py build ) || die "El build falló. Revisa $LOG y las notas de troubleshooting de la skill."
  ok "Build terminado: $APP_DIR/build/my_app.bin"
fi

# ---- summary --------------------------------------------------------------

printf '\n%s========================================================%s\n' "$C_GREEN" "$C_RESET"
printf '%sListo.%s\n' "$C_GREEN$C_BOLD" "$C_RESET"
printf '  ESP-IDF : %s\n' "$(idf.py --version 2>&1 | head -1)"
if [ "$SKIP_EMU" -eq 0 ]; then
  printf '  kode-emu: %s\n' "$HOME/.local/bin/kode-emu"
fi
printf '  App     : %s\n' "$APP_DIR"
printf '  Log     : %s\n' "$LOG"
printf '\nSiguientes pasos:\n'
printf '  cd "%s"\n' "$APP_DIR"
printf '  # edita project(...) en CMakeLists.txt y KODE_APP_MANIFEST en main/app_main.c\n'
if [ "$SKIP_EMU" -eq 0 ]; then
  printf '  kode-emu run .        # probar sin placa (abre una ventana)\n'
fi
printf '  idf.py -p /dev/cu.usbmodem* flash monitor   # en la placa, cable de datos\n'
printf '\nPara volver a KodeOS desde la app: Back + izquierda, 2 s.\n'
printf '%s========================================================%s\n' "$C_GREEN" "$C_RESET"
