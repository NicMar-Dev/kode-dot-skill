#!/usr/bin/env bash
# Build every Kode Dot app template with the real ESP-IDF toolchain.
#
# For each assets/app_* directory that has a top-level CMakeLists.txt, this
# script copies the template to an isolated temporary directory, runs
# `idf.py set-target esp32p4` and `idf.py build`, and removes the temporary
# copy. The component manager fetches the kode SDK and kbsp from GitHub during
# the build, so network access is required on the first build.
#
# It is compatible with macOS's bash 3.2 as well as Linux bash.
#
# Usage:
#   scripts/ci-build.sh [options] [template ...]
#
# Options:
#   --check-prereqs   Check local prerequisites (ESP-IDF, Python, PyYAML) and exit.
#                     Exits 0 when ready, 1 when something required is missing.
#   --skip-validate   Do not run scripts/validate.sh before building.
#                     (Alias: --no-validate)
#   --validate        Run scripts/validate.sh first (default).
#   -h, --help        Show this help and exit.
#
# Template arguments may be directory names (app_imu), relative or absolute
# paths (assets/app_imu), or bare names with the app_ prefix omitted (imu).
# With no template arguments, every assets/app_* with CMakeLists.txt is built.
#
# Environment:
#   IDF_PATH          Optional path to an ESP-IDF 6.1.1 checkout. If idf.py is
#                     not already in PATH, $IDF_PATH/export.sh is sourced.
#   IDF_TARGET        Forced to esp32p4 for the build.
#   TMPDIR            Where isolated build copies are created (default /tmp).
#
# Exit status:
#   0  all requested templates built (or --check-prereqs passed)
#   1  validation, ESP-IDF discovery, or one or more template builds failed
#   2  invalid command-line usage
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)" || exit 1
IDF_VERSION_WANTED="v6.1.1"
TARGET="esp32p4"
RUN_VALIDATE=1
CHECK_PREREQS=0
TMP_ROOT=""

usage() {
  cat <<'EOF'
Build every Kode Dot app template with ESP-IDF (target esp32p4).

Usage:
  scripts/ci-build.sh [options] [template ...]

Options:
  --check-prereqs   Check bash, validate.sh dependencies and ESP-IDF; exit.
                    Exits 0 when ready, 1 when something required is missing.
  --skip-validate   Do not run scripts/validate.sh before building.
                    (Alias: --no-validate)
  --validate        Run scripts/validate.sh first (default).
  -h, --help        Show this help.

With no template arguments, builds every assets/app_* directory with a
top-level CMakeLists.txt. Arguments select templates by directory name
(app_imu), path (assets/app_imu), or bare name (imu).

ESP-IDF discovery:
  1. If idf.py is already in PATH, it is used as-is.
  2. Otherwise, if IDF_PATH is set, $IDF_PATH/export.sh is sourced (if present).
  3. Otherwise ~/esp/esp-idf/export.sh and
     ~/.espressif/tools/activate_idf_v6.1.1.sh are tried when present.
  If none yields idf.py, the script prints installation/activation instructions
  and exits non-zero. ESP-IDF v6.1.1 with esp32p4 support is expected.

Each template is copied to a temporary directory (excluding build,
managed_components, dist, .git and generated sdkconfig files), configured
for esp32p4, and built with `idf.py build`. The component manager downloads
the kode SDK and kbsp over the network on the first build. Temporary copies
are removed on exit. A pass/fail summary is printed at the end.

Examples:
  scripts/ci-build.sh
  scripts/ci-build.sh --skip-validate app_imu app_minimal_c
  scripts/ci-build.sh --check-prereqs
EOF
}

cleanup() {
  if [ -n "${TMP_ROOT:-}" ] && [ -d "$TMP_ROOT" ]; then
    rm -rf "$TMP_ROOT"
  fi
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
trap 'exit 129' HUP

TMP_ROOT="$(mktemp -d "${TMPDIR:-/tmp}/kode-ci-build.XXXXXX")" || {
  printf 'ERROR: could not create a temporary directory under %s\n' "${TMPDIR:-/tmp}" >&2
  exit 1
}
REQUESTED="$TMP_ROOT/requested.txt"
: > "$REQUESTED"

while [ $# -gt 0 ]; do
  case "$1" in
    -h|--help)
      usage
      exit 0
      ;;
    --check-prereqs)
      CHECK_PREREQS=1
      ;;
    --skip-validate|--no-validate)
      RUN_VALIDATE=0
      ;;
    --validate)
      RUN_VALIDATE=1
      ;;
    --)
      shift
      while [ $# -gt 0 ]; do
        printf '%s\n' "$1" >> "$REQUESTED"
        shift
      done
      break
      ;;
    -*)
      printf 'ERROR: unknown option: %s\n\n' "$1" >&2
      usage >&2
      exit 2
      ;;
    *)
      printf '%s\n' "$1" >> "$REQUESTED"
      ;;
  esac
  shift
done

print_idf_guidance() {
  cat >&2 <<EOF
ESP-IDF ${IDF_VERSION_WANTED} was not found.

Install ESP-IDF ${IDF_VERSION_WANTED} (with esp32p4 support), then activate it
in this shell before running this script:

  Option A - Espressif Installation Manager (EIM):
    Install EIM (or use the VS Code ESP-IDF extension), then:
      eim install -i ${IDF_VERSION_WANTED}
      . ~/.espressif/tools/activate_idf_${IDF_VERSION_WANTED}.sh

  Option B - git checkout:
      git clone -b ${IDF_VERSION_WANTED} --recursive https://github.com/espressif/esp-idf.git ~/esp/esp-idf
      ~/esp/esp-idf/install.sh esp32p4
      . ~/esp/esp-idf/export.sh

  Option C - use an existing ESP-IDF ${IDF_VERSION_WANTED} checkout:
      export IDF_PATH=/path/to/esp-idf
      . "\$IDF_PATH/export.sh"

Verify with:
      idf.py --version    # expected: ESP-IDF ${IDF_VERSION_WANTED}

This script also auto-discovers ~/esp/esp-idf/export.sh and
~/.espressif/tools/activate_idf_${IDF_VERSION_WANTED}.sh when IDF_PATH is unset.
See references/project-setup.md for platform prerequisites.
EOF
}

source_idf_script() {
  local script="$1"
  local log="$TMP_ROOT/idf-activate.log"
  printf 'Activating ESP-IDF via %s\n' "$script"
  # ESP-IDF activation scripts are not written for `set -u`.
  set +u
  # shellcheck source=/dev/null
  if . "$script" >"$log" 2>&1; then
    set -u
    return 0
  fi
  set -u
  printf 'Warning: could not activate ESP-IDF from %s\n' "$script" >&2
  if [ -s "$log" ]; then
    while IFS= read -r line; do
      printf '  %s\n' "$line" >&2
    done < "$log"
  fi
  return 1
}

activate_idf() {
  local candidate
  local dir
  local seen

  if command -v idf.py >/dev/null 2>&1; then
    if [ -n "${IDF_PATH:-}" ]; then
      export IDF_PATH
    fi
    return 0
  fi

  if [ -n "${IDF_PATH:-}" ]; then
    export IDF_PATH
    if [ -f "$IDF_PATH/export.sh" ]; then
      source_idf_script "$IDF_PATH/export.sh" || true
    else
      printf 'Warning: IDF_PATH is set to %s but export.sh was not found there.\n' "$IDF_PATH" >&2
    fi
    command -v idf.py >/dev/null 2>&1
    return $?
  fi

  # No IDF_PATH: try the usual local installs.
  seen=""
  for candidate in \
    "$HOME/esp/esp-idf/export.sh" \
    "$HOME/.espressif/tools/activate_idf_${IDF_VERSION_WANTED}.sh" \
    "$HOME"/.espressif/tools/activate_idf_v6.1*.sh; do
    [ -f "$candidate" ] || continue
    # Avoid sourcing the same file twice when the glob matches the exact path.
    if [ "$candidate" = "$seen" ]; then
      continue
    fi
    seen="$candidate"
    if [ -z "${IDF_PATH:-}" ] && [ "$(basename "$candidate")" = "export.sh" ]; then
      dir="$(cd "$(dirname "$candidate")" && pwd)" || dir=""
      if [ -n "$dir" ]; then
        export IDF_PATH="$dir"
      fi
    fi
    source_idf_script "$candidate" || true
    if command -v idf.py >/dev/null 2>&1; then
      return 0
    fi
  done

  command -v idf.py >/dev/null 2>&1
}

idf_version() {
  local out
  out="$(idf.py --version 2>&1 | head -n 1 || true)"
  printf '%s' "$out"
}

if [ "$CHECK_PREREQS" -eq 1 ]; then
  printf 'Prerequisite check for scripts/ci-build.sh\n'
  missing=0

  printf '  bash: %s (%s)\n' "${BASH_VERSION:-unknown}" "$(command -v bash || printf 'not found')"

  if [ -f "$ROOT/scripts/validate.sh" ]; then
    printf '  scripts/validate.sh: OK\n'
  else
    printf '  scripts/validate.sh: MISSING\n'
    missing=$((missing + 1))
  fi

  if command -v python3 >/dev/null 2>&1; then
    printf '  python3: OK (%s)\n' "$(command -v python3)"
    if python3 -c 'import yaml' >/dev/null 2>&1; then
      printf '  PyYAML: OK\n'
    else
      printf '  PyYAML: MISSING (needed by scripts/validate.sh; install with: python3 -m pip install pyyaml)\n'
      missing=$((missing + 1))
    fi
  else
    printf '  python3: MISSING (needed by scripts/validate.sh)\n'
    missing=$((missing + 1))
  fi

  if activate_idf; then
    IDF_VER="$(idf_version)"
    if [ -n "$IDF_VER" ]; then
      printf '  ESP-IDF: %s\n' "$IDF_VER"
    else
      printf '  ESP-IDF: found idf.py at %s\n' "$(command -v idf.py)"
    fi
    printf '  idf.py: %s\n' "$(command -v idf.py)"
    printf '  IDF_PATH: %s\n' "${IDF_PATH:-<not set>}"
    case "$IDF_VER" in
      *v6.1*)
        ;;
      *)
        printf '  WARNING: templates target ESP-IDF 6.1.x (expected %s)\n' "$IDF_VERSION_WANTED"
        ;;
    esac
  else
    printf '  ESP-IDF %s: MISSING (idf.py not found)\n' "$IDF_VERSION_WANTED"
    print_idf_guidance
    missing=$((missing + 1))
  fi

  if [ "$missing" -ne 0 ]; then
    printf 'Prerequisite check FAILED (%s missing).\n' "$missing" >&2
    exit 1
  fi
  printf 'All prerequisites found.\n'
  exit 0
fi

if [ "$RUN_VALIDATE" -eq 1 ]; then
  if [ ! -f "$ROOT/scripts/validate.sh" ]; then
    printf 'ERROR: scripts/validate.sh not found under %s\n' "$ROOT" >&2
    exit 1
  fi
  printf '==> Running scripts/validate.sh\n'
  if ! bash "$ROOT/scripts/validate.sh"; then
    printf 'ERROR: scripts/validate.sh failed; not building templates.\n' >&2
    exit 1
  fi
fi

if ! activate_idf; then
  printf '\nERROR: ESP-IDF %s is required to build the templates.\n\n' "$IDF_VERSION_WANTED" >&2
  print_idf_guidance
  exit 1
fi

IDF_VER="$(idf_version)"
printf '==> Using %s\n' "${IDF_VER:-ESP-IDF (idf.py at $(command -v idf.py))}"
printf '    IDF_PATH: %s\n' "${IDF_PATH:-<not set>}"
case "$IDF_VER" in
  *v6.1*)
    ;;
  *)
    printf '    WARNING: expected ESP-IDF v6.1.x (%s); continuing anyway.\n' "$IDF_VERSION_WANTED" >&2
    ;;
esac

LIST_FILE="$TMP_ROOT/templates.txt"
: > "$LIST_FILE"

if [ -s "$REQUESTED" ]; then
  while IFS= read -r entry; do
    [ -n "$entry" ] || continue
    if [ -d "$entry" ] && [ -f "$entry/CMakeLists.txt" ]; then
      path="$(cd "$entry" && pwd)" || exit 1
    elif [ -d "$ROOT/assets/$entry" ] && [ -f "$ROOT/assets/$entry/CMakeLists.txt" ]; then
      path="$ROOT/assets/$entry"
    elif [ -d "$ROOT/assets/app_$entry" ] && [ -f "$ROOT/assets/app_$entry/CMakeLists.txt" ]; then
      path="$ROOT/assets/app_$entry"
    else
      printf 'ERROR: template not found or has no top-level CMakeLists.txt: %s\n' "$entry" >&2
      exit 2
    fi
    printf '%s\n' "$path" >> "$LIST_FILE"
  done < "$REQUESTED"
else
  for path in "$ROOT"/assets/app_*; do
    [ -d "$path" ] || continue
    [ -f "$path/CMakeLists.txt" ] || continue
    printf '%s\n' "$path" >> "$LIST_FILE"
  done
fi

if [ ! -s "$LIST_FILE" ]; then
  printf 'ERROR: no templates found (looked for assets/app_*/CMakeLists.txt).\n' >&2
  exit 1
fi

mkdir -p "$TMP_ROOT/builds" || exit 1

build_template() {
  local src="$1"
  local name="$2"
  local dest="$TMP_ROOT/builds/$name"

  rm -rf "$dest"
  printf '\n==> [%s] Copying template to isolated temp directory\n' "$name"
  if ! cp -R "$src" "$dest"; then
    printf 'ERROR: [%s] copy to temporary directory failed\n' "$name" >&2
    return 1
  fi

  # Never carry generated state from the working tree into the build copy.
  rm -rf "$dest/build" "$dest/managed_components" "$dest/dist" "$dest/.git"
  rm -f "$dest/sdkconfig" "$dest/sdkconfig.old" "$dest/dependencies.lock"

  export IDF_TARGET="$TARGET"
  printf '==> [%s] Target %s, running idf.py set-target + build\n' "$name" "$TARGET"
  printf '    (the component manager fetches kode-sdk and kbsp over the network)\n'

  # The copy has no sdkconfig, so pin the target explicitly before building.
  if ! idf.py -C "$dest" set-target "$TARGET" < /dev/null; then
    printf 'ERROR: [%s] idf.py set-target %s failed\n' "$name" "$TARGET" >&2
    rm -rf "$dest"
    return 1
  fi

  if ! idf.py -C "$dest" build < /dev/null; then
    printf 'ERROR: [%s] idf.py build failed\n' "$name" >&2
    rm -rf "$dest"
    return 1
  fi

  if [ -n "${KODE_IMAGE_DIR:-}" ]; then
    mkdir -p "$KODE_IMAGE_DIR" || return 1
    cp "$dest/build/$name.bin" "$KODE_IMAGE_DIR/" || return 1
  fi
  printf '==> [%s] Build succeeded\n' "$name"
  rm -rf "$dest"
  return 0
}

RESULTS="$TMP_ROOT/results.txt"
: > "$RESULTS"
TOTAL=0
PASS_COUNT=0
FAIL_COUNT=0

while IFS= read -r template_dir <&3; do
  [ -n "$template_dir" ] || continue
  TOTAL=$((TOTAL + 1))
  template_name="$(basename "$template_dir")"
  if build_template "$template_dir" "$template_name"; then
    PASS_COUNT=$((PASS_COUNT + 1))
    printf 'PASS %s\n' "$template_name" >> "$RESULTS"
    printf '==> [%s] RESULT: PASS\n' "$template_name"
  else
    FAIL_COUNT=$((FAIL_COUNT + 1))
    printf 'FAIL %s\n' "$template_name" >> "$RESULTS"
    printf '==> [%s] RESULT: FAIL\n' "$template_name"
  fi
done 3< "$LIST_FILE"

printf '\n==> Build summary (%s template(s), target %s, %s)\n' \
  "$TOTAL" "$TARGET" "${IDF_VER:-ESP-IDF}"
while IFS= read -r line; do
  printf '  %s\n' "$line"
done < "$RESULTS"
printf '  %s passed, %s failed\n' "$PASS_COUNT" "$FAIL_COUNT"

if [ "$FAIL_COUNT" -ne 0 ]; then
  exit 1
fi
exit 0
