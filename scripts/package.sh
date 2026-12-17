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
  "$ROOT/agents" \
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
  files=(SKILL.md references/index.md)
  for f in "$ROOT"/references/*.md; do
    f="${f#"$ROOT"/}"
    if [ "$f" != references/index.md ]; then files+=("$f"); fi
  done
  files+=(assets/README.md ci/README.md)
  for f in "${files[@]}"; do
    printf -- '- %s\n' "$f"
  done
  for f in "${files[@]}"; do
    printf '\n\n---\n\n# Archivo: %s\n\n' "$f"
    python3 "$ROOT/scripts/render-links.py" "$ROOT/$f" "$VERSION"
  done
} > "kode-dot-$VERSION.md"

sha256sum "kode-dot-$VERSION.zip" "kode-dot-$VERSION.tar.gz" "kode-dot-$VERSION.md" > SHA256SUMS

printf 'Built in %s\n' "$DIST"
ls -lh "kode-dot-$VERSION.zip" "kode-dot-$VERSION.tar.gz" "kode-dot-$VERSION.md" SHA256SUMS
