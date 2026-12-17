#!/usr/bin/env bash
# Read-only check of the upstream versions the skill tracks.
# Usage: bash scripts/check-upstream.sh
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

say() { printf '\n== %s ==\n' "$1"; }
have_gh=0
command -v gh >/dev/null 2>&1 && gh auth status >/dev/null 2>&1 && have_gh=1

fetch_release() {
  local repo="$1"
  if [ "$have_gh" -eq 1 ]; then
    gh release view --repo "kodediy/$repo" --json tagName,publishedAt \
      --jq '"\(.tagName)  \(.publishedAt)"' 2>/dev/null && return 0
  fi
  curl -fsSL "https://api.github.com/repos/kodediy/$repo/releases/latest" 2>/dev/null \
    | python3 -c 'import json,sys; d=json.load(sys.stdin); print(d["tag_name"], " ", d["published_at"])' 2>/dev/null \
    || return 1
}

tags() {
  local repo="$1"
  git ls-remote --tags "https://github.com/kodediy/$repo.git" 2>/dev/null \
    | sed 's#.*refs/tags/##' | grep -v '\^{}' | sort -V | tail -6 \
    || return 1
}

status=0
unavailable() {
  echo "unavailable" >&2
  status=2
}

compare_version() {
  local expected
  expected="$(awk -v key="$1:" '$1 == key {print $2}' "$ROOT/LAST_VERIFIED")"
  if [ "$expected" != "$2" ]; then
    printf 'Version drift for %s (expected %s, found %s)\n' "$1" "$expected" "$2"
    if [ "$status" -eq 0 ]; then status=1; fi
  fi
}

release() {
  local result
  if result="$(fetch_release "$1")" && [ -n "$result" ]; then
    echo "$result"
    compare_version "${2:-$1}" "${result%% *}"
  else
    unavailable
  fi
}

say "Local"
printf 'VERSION       %s\n' "$(tr -d '[:space:]' < "$ROOT/VERSION")"
printf 'LAST_VERIFIED\n'
cat "$ROOT/LAST_VERIFIED"

say "kode-sdk"
release kode-sdk
tags kode-sdk || unavailable

say "KodeOS"
release KodeOS kodeos

say "kode-emu"
release kode-emu

say "kode-app-template pin"
if pin="$(curl -fsSL https://raw.githubusercontent.com/kodediy/kode-app-template/main/main/idf_component.yml |
    awk '/version:/ {print $2; exit}')" && [ -n "$pin" ]; then
  echo "$pin"
  if ! grep -Fq "(pins $pin)" "$ROOT/LAST_VERIFIED"; then
    echo "Template pin changed"
    if [ "$status" -eq 0 ]; then status=1; fi
  fi
else
  unavailable
fi

say "Module SDKs (published releases)"
for r in kode-camera-sdk kode-mesh-sdk kode-robotics-sdk kode-fck-sdk; do
  printf '\n%s\n' "$r"
  release "$r"
done

say "Docs"
if agents="$(curl -fsSL https://docs.kode.diy/agents.md)" && [ -n "$agents" ]; then
  echo "agents.md retrieved"
else
  unavailable
fi
docs_status=0
bash "$ROOT/scripts/check-docs.sh" || docs_status=$?
if [ "$docs_status" -ne 0 ]; then
  if [ "$docs_status" -gt "$status" ]; then status="$docs_status"; fi
  echo "Docs check failed. Review the report before packaging."
fi

say "Catalog rule B1"
curl -fsSL https://raw.githubusercontent.com/kodediy/kode-apps/develop/RULES.md 2>/dev/null \
  | grep '^| B1 ' || unavailable

printf '\nReview results against LAST_VERIFIED. Follow references/maintenance.md before refreshing or packaging.\n'
exit "$status"
