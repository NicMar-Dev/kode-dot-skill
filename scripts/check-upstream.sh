#!/usr/bin/env bash
# Read-only check of the upstream versions the skill tracks.
# Usage: bash scripts/check-upstream.sh
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

say() { printf '\n== %s ==\n' "$1"; }
have_gh=0
command -v gh >/dev/null 2>&1 && gh auth status >/dev/null 2>&1 && have_gh=1

release() {
  local repo="$1"
  if [ "$have_gh" -eq 1 ]; then
    gh release view --repo "kodediy/$repo" --json tagName,publishedAt \
      --jq '"\(.tagName)  \(.publishedAt)"' 2>/dev/null && return 0
  fi
  curl -fsSL "https://api.github.com/repos/kodediy/$repo/releases/latest" 2>/dev/null \
    | python3 -c 'import json,sys; d=json.load(sys.stdin); print(d.get("tag_name","?"), " ", d.get("published_at","?"))' 2>/dev/null \
    || echo "unavailable"
}

tags() {
  local repo="$1"
  git ls-remote --tags "https://github.com/kodediy/$repo.git" 2>/dev/null \
    | sed 's#.*refs/tags/##' | grep -v '\^{}' | sort -V | tail -6 \
    || echo "unavailable"
}

say "Local"
printf 'VERSION       %s\n' "$(tr -d '[:space:]' < "$ROOT/VERSION")"
printf 'LAST_VERIFIED\n'
cat "$ROOT/LAST_VERIFIED"

say "kode-sdk"
release kode-sdk
tags kode-sdk

say "KodeOS"
release KodeOS

say "kode-emu"
release kode-emu

say "kode-app-template pin"
curl -fsSL https://raw.githubusercontent.com/kodediy/kode-app-template/main/main/idf_component.yml 2>/dev/null \
  | grep -E 'version:' | head -3 || echo "unavailable"

say "Module SDKs (latest 3 tags)"
for r in kode-camera-sdk kode-mesh-sdk kode-robotics-sdk kode-fck-sdk; do
  printf '\n%s\n' "$r"
  tags "$r"
done

say "Docs"
printf 'sitemap URLs: '
curl -fsSL https://docs.kode.diy/sitemap.xml 2>/dev/null | grep -c '<loc>' || echo "unavailable"
printf 'agents.md bytes: '
curl -fsSL https://docs.kode.diy/agents.md 2>/dev/null | wc -c || echo "unavailable"
if ! bash "$ROOT/scripts/check-docs.sh"; then
  printf '\nDocs baseline drift detected; review changed pages before packaging.\n'
fi

say "Catalog rule B1"
curl -fsSL https://raw.githubusercontent.com/kodediy/kode-apps/develop/RULES.md 2>/dev/null \
  | grep '^| B1 ' | cut -c1-220 || echo "unavailable"

cat <<'EOF'

Next:
  1. Compare with VERSION/LAST_VERIFIED.
  2. If kode-sdk changed, diff kode.h, kode_sys.h, kscreen.h, kui.h.
  3. Update references/versions.md, standard-api.md, CHANGELOG.md,
     VERSION, LAST_VERIFIED and the template pins.
  4. If docs drift is reported, review those pages and only run
     scripts/check-docs.sh --update after updating the skill.
  5. Run scripts/package.sh.
EOF
