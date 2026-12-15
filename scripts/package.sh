#!/usr/bin/env bash
# Build the distributable skill: ZIP, tar.gz, single Markdown and checksums.
# Usage: bash scripts/package.sh
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VERSION="$(tr -d '[:space:]' < "$ROOT/VERSION")"
DIST="$ROOT/dist"
STAGE="$DIST/kode-dot"

rm -rf "$DIST"
mkdir -p "$STAGE"

# The files that travel with the skill. The repo is the skill root.
cp -R \
  "$ROOT/SKILL.md" \
  "$ROOT/README.md" \
  "$ROOT/README.es.md" \
  "$ROOT/LICENSE" \
  "$ROOT/NOTICE.md" \
  "$ROOT/CHANGELOG.md" \
  "$ROOT/VERSION" \
  "$ROOT/LAST_VERIFIED" \
  "$ROOT/references" \
  "$ROOT/assets" \
  "$ROOT/scripts" \
  "$ROOT/ci" \
  "$STAGE/"

# Never ship generated build output, caches or logs.
find "$STAGE" -type d \( -name build -o -name managed_components -o -name __pycache__ -o -name .git \) -prune -exec rm -rf {} +
find "$STAGE" -type f \( -name 'sdkconfig' -o -name 'sdkconfig.old' -o -name 'dependencies.lock' -o -name '*.log' -o -name '*.zip' -o -name '*.tar.gz' \) -delete
find "$STAGE" -name '.DS_Store' -delete

cd "$DIST"
zip -qr "kode-dot-$VERSION.zip" kode-dot
tar czf "kode-dot-$VERSION.tar.gz" kode-dot

{
  printf '# Kode Dot — skill %s (single Markdown)\n\n' "$VERSION"
  printf 'Last verified: %s\n\n' "$(grep '^date:' "$ROOT/LAST_VERIFIED" | cut -d' ' -f2)"
  printf 'The complete projects, scripts and CI template are in the ZIP, under `kode-dot/assets/`, `kode-dot/scripts/` and `kode-dot/ci/`.\n\n'
  printf '## Index\n\n'
  for f in SKILL.md references/index.md references/project-setup.md references/versions.md \
           references/standard-api.md references/c-for-kode.md references/ui-and-display.md \
           references/lvgl-cookbook.md references/kody-and-assets.md references/active-objects.md references/kode-sys.md references/hardware.md \
           references/emulator-and-modules.md references/module-recipes.md references/recipes.md \
           references/power-and-security.md references/console.md \
           references/testing-and-tools.md references/publishing.md \
           references/troubleshooting.md references/arduino.md assets/README.md \
           ci/README.md; do
    printf -- '- %s\n' "$f"
  done
  for f in SKILL.md references/index.md references/project-setup.md references/versions.md \
           references/standard-api.md references/c-for-kode.md references/ui-and-display.md \
           references/lvgl-cookbook.md references/kody-and-assets.md references/active-objects.md references/kode-sys.md references/hardware.md \
           references/emulator-and-modules.md references/module-recipes.md references/recipes.md \
           references/power-and-security.md references/console.md \
           references/testing-and-tools.md references/publishing.md \
           references/troubleshooting.md references/arduino.md assets/README.md \
           ci/README.md; do
    printf '\n\n---\n\n# Archivo: %s\n\n' "$f"
    cat "$ROOT/$f"
  done
} > "kode-dot-$VERSION.md"

sha256sum "kode-dot-$VERSION.zip" "kode-dot-$VERSION.tar.gz" "kode-dot-$VERSION.md" > SHA256SUMS

printf 'Built in %s\n' "$DIST"
ls -lh "kode-dot-$VERSION.zip" "kode-dot-$VERSION.tar.gz" "kode-dot-$VERSION.md" SHA256SUMS
