#!/usr/bin/env bash
# Compare every https://docs.kode.diy sitemap page's .md endpoint with the
# SHA-256 baseline in scripts/docs-manifest.tsv.
# Read-only unless --update is given.
#
# The docs site rate-limits bursts (~100 requests/window) with HTTP 429 and a
# Retry-After header; the checker waits and retries automatically.
#
# Usage:
#   bash scripts/check-docs.sh [--manifest FILE]
#   bash scripts/check-docs.sh --update [--allow-missing] [--manifest FILE]
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BASE_URL="https://docs.kode.diy"
DEFAULT_MANIFEST="$ROOT/scripts/docs-manifest.tsv"
MANIFEST="$DEFAULT_MANIFEST"
UPDATE=0
ALLOW_MISSING=0
JOBS="${DOCS_JOBS:-8}"
TMP_MANIFEST=""
OUTDIR=""

case "${BASH_SOURCE[0]}" in
  /*) SELF="${BASH_SOURCE[0]}" ;;
  *) SELF="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/$(basename "${BASH_SOURCE[0]}")" ;;
esac

say() { printf '\n== %s ==\n' "$1"; }

usage() {
  cat <<'EOF'
Usage:
  scripts/check-docs.sh [--manifest FILE]
  scripts/check-docs.sh --update [--allow-missing] [--manifest FILE]

Fetch https://docs.kode.diy/sitemap.xml, check every URL's markdown endpoint
and compare its SHA-256 with the baseline manifest (default:
scripts/docs-manifest.tsv).

Options:
  --update          Refresh the manifest from the live site (writes FILE).
  --allow-missing   With --update, allow previously hashed pages that no longer
                    have a .md endpoint to be recorded as "-"; otherwise abort.
  --manifest FILE   Use FILE instead of scripts/docs-manifest.tsv.
  -h, --help        Show this help.

Environment:
  DOCS_JOBS         Number of parallel fetches (default: 8).
EOF
}

cleanup() {
  if [ -n "${OUTDIR:-}" ] && [ -d "$OUTDIR" ]; then
    rm -rf "$OUTDIR"
  fi
  if [ -n "${TMP_MANIFEST:-}" ] && [ -e "$TMP_MANIFEST" ]; then
    rm -f "$TMP_MANIFEST"
  fi
}

url_path() {
  local url="$1"
  case "$url" in
    "$BASE_URL") printf '/' ;;
    "$BASE_URL"/*) printf '%s' "${url#"$BASE_URL"}" ;;
    *) return 1 ;;
  esac
}

display_url() {
  local path
  if path="$(url_path "$1" 2>/dev/null)"; then
    printf '%s' "$path"
  else
    printf '%s' "$1"
  fi
}

markdown_path_for() {
  case "$1" in
    */) printf '%sindex.md' "$1" ;;
    *) printf '%s.md' "$1" ;;
  esac
}

sha256_file() {
  local file="$1"
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$file" | awk '{print $1}'
  elif command -v shasum >/dev/null 2>&1; then
    shasum -a 256 "$file" | awk '{print $1}'
  else
    return 1
  fi
}

count_lines() {
  wc -l < "$1" | tr -d '[:space:]'
}

retry_after_seconds() {
  local hdr="$1" value=""
  if [ -f "$hdr" ]; then
    value="$(tr -d '\r' < "$hdr" | awk 'tolower($1) == "retry-after:" {print $2; exit}')"
  fi
  case "$value" in
    ''|*[!0-9]*) value=60 ;;
  esac
  if [ "$value" -gt 120 ]; then
    value=120
  fi
  printf '%s' "$value"
}

# Internal xargs worker: --fetch-one OUTDIR IDX URL MDPATH
fetch_one() {
  local outdir="$1" idx="$2" url="$3" mdpath="$4"
  local meta="$outdir/$idx.meta"
  local body="$outdir/$idx.body"
  local err="$outdir/$idx.err"
  local hdr="$outdir/$idx.hdr"
  local mdurl="$BASE_URL$mdpath"
  local attempt=1 max_attempts=5
  local result rc http_code ctype detail sha size sleep_for retry_after

  while [ "$attempt" -le "$max_attempts" ]; do
    result="$(curl -sS -L --connect-timeout 10 --max-time 30 \
      -D "$hdr" -o "$body" -w $'%{http_code}\t%{content_type}' "$mdurl" 2>"$err")"
    rc=$?
    if [ "$rc" -eq 0 ]; then
      http_code="${result%%$'\t'*}"
      ctype="${result#*$'\t'}"
      case "$http_code" in
        429)
          if [ "$attempt" -lt "$max_attempts" ]; then
            retry_after="$(retry_after_seconds "$hdr")"
            sleep "$((retry_after + 1))"
            attempt=$((attempt + 1))
            continue
          fi
          ;;
        500|502|503|504)
          if [ "$attempt" -lt "$max_attempts" ]; then
            sleep_for=$((attempt * 2))
            sleep "$sleep_for"
            attempt=$((attempt + 1))
            continue
          fi
          ;;
      esac
      case "$http_code" in
        200)
          case "$ctype" in
            text/markdown*|text/x-markdown*)
              sha="$(sha256_file "$body")" || sha=""
              if [ -n "$sha" ]; then
                size="$(wc -c < "$body" | tr -d '[:space:]')"
                printf '%s\tok\t%s\t%s\t%s\t-\n' "$url" "$sha" "$size" "$mdpath" > "$meta"
              else
                printf '%s\terror\t-\t0\t-\tsha256 tool unavailable\n' "$url" > "$meta"
              fi
              ;;
            *)
              detail="$(printf 'HTTP 200 non-markdown (%s)' "$ctype" | tr '\t\n\r' '   ' | cut -c1-160)"
              printf '%s\tno_md\t-\t0\t-\t%s\n' "$url" "$detail" > "$meta"
              ;;
          esac
          ;;
        404|410)
          printf '%s\tno_md\t-\t0\t-\tHTTP %s\n' "$url" "$http_code" > "$meta"
          ;;
        *)
          printf '%s\terror\t-\t0\t-\tHTTP %s\n' "$url" "$http_code" > "$meta"
          ;;
      esac
      rm -f "$body" "$err" "$hdr"
      return 0
    fi
    if [ "$attempt" -lt "$max_attempts" ]; then
      sleep_for=$((attempt * 2))
      sleep "$sleep_for"
      attempt=$((attempt + 1))
      continue
    fi
    detail="$(tr '\t\n\r' '   ' < "$err" 2>/dev/null | cut -c1-160)"
    if [ -n "$detail" ]; then
      printf '%s\terror\t-\t0\t-\t%s\n' "$url" "$detail" > "$meta"
    else
      printf '%s\terror\t-\t0\t-\tcurl exit %s\n' "$url" "$rc" > "$meta"
    fi
    rm -f "$body" "$err" "$hdr"
    return 0
  done
  rm -f "$body" "$err" "$hdr"
  return 0
}

main() {
  local path mdpath url idx manifest_total manifest_hashed manifest_unhashable
  local sitemap_url sitemap_count meta_file meta_count ok_count
  local changed_count new_count removed_count failed_count skipped_count drift
  local manifest_dir lost err_lines unhashable
  local sitemap_try sitemap_ok sitemap_code sitemap_rc retry_after
  local u old_sha new_sha old_bytes new_bytes src st sha bytes detail
  local j_idx j_url j_md

  while [ "$#" -gt 0 ]; do
    case "$1" in
      --update) UPDATE=1 ;;
      --allow-missing) ALLOW_MISSING=1 ;;
      --manifest)
        if [ "$#" -lt 2 ]; then
          printf 'error: --manifest requires a file\n' >&2
          exit 2
        fi
        MANIFEST="$2"
        shift
        ;;
      -h|--help)
        usage
        exit 0
        ;;
      *)
        printf 'error: unknown argument: %s\n' "$1" >&2
        usage >&2
        exit 2
        ;;
    esac
    shift
  done

  case "$JOBS" in
    ''|*[!0-9]*|0)
      printf 'error: DOCS_JOBS must be a positive integer\n' >&2
      exit 2
      ;;
  esac
  if ! sha256_file /dev/null >/dev/null 2>&1; then
    printf 'error: need sha256sum or shasum to compute SHA-256\n' >&2
    exit 2
  fi

  if [ "$UPDATE" -eq 0 ] && [ ! -f "$MANIFEST" ]; then
    printf 'error: manifest not found: %s\n' "$MANIFEST" >&2
    printf 'hint: run bash scripts/check-docs.sh --update\n' >&2
    exit 2
  fi
  if [ "$UPDATE" -eq 1 ]; then
    manifest_dir="$(dirname "$MANIFEST")"
    if [ ! -d "$manifest_dir" ]; then
      printf 'error: manifest directory does not exist: %s\n' "$manifest_dir" >&2
      exit 2
    fi
    if [ ! -w "$manifest_dir" ]; then
      printf 'error: manifest directory is not writable: %s\n' "$manifest_dir" >&2
      exit 2
    fi
  fi
  if [ -f "$MANIFEST" ]; then
    if [ -n "$(awk -F '\t' '!/^#/ && NF && NF != 4 {print NR}' "$MANIFEST")" ]; then
      printf 'error: malformed manifest %s (expected 4 tab-separated fields)\n' "$MANIFEST" >&2
      exit 2
    fi
    if [ -n "$(awk -F '\t' '!/^#/ && NF == 4 {print $1}' "$MANIFEST" | LC_ALL=C sort | uniq -d)" ]; then
      printf 'error: duplicate URLs in manifest %s\n' "$MANIFEST" >&2
      exit 2
    fi
  fi

  OUTDIR="$(mktemp -d "${TMPDIR:-/tmp}/kode-docs.XXXXXX")" || {
    printf 'error: could not create temporary directory\n' >&2
    exit 2
  }
  trap cleanup EXIT
  trap 'exit 130' INT TERM HUP

  : > "$OUTDIR/old.rows"
  if [ -f "$MANIFEST" ]; then
    awk -F '\t' '!/^#/ && NF == 4 {print}' "$MANIFEST" \
      | LC_ALL=C sort -k1,1 > "$OUTDIR/old.rows"
  fi

  sitemap_url="$BASE_URL/sitemap.xml"
  sitemap_try=1
  sitemap_ok=0
  sitemap_code=""
  while [ "$sitemap_try" -le 5 ]; do
    sitemap_code="$(curl -sS -L --connect-timeout 10 --max-time 30 \
      -D "$OUTDIR/sitemap.hdr" -o "$OUTDIR/sitemap.xml" \
      -w '%{http_code}' "$sitemap_url" 2>"$OUTDIR/sitemap.err")"
    sitemap_rc=$?
    if [ "$sitemap_rc" -eq 0 ] && [ "$sitemap_code" = "200" ]; then
      sitemap_ok=1
      break
    fi
    if [ "$sitemap_try" -lt 5 ]; then
      if [ "$sitemap_rc" -eq 0 ] && [ "$sitemap_code" = "429" ]; then
        retry_after="$(retry_after_seconds "$OUTDIR/sitemap.hdr")"
        sleep "$((retry_after + 1))"
      elif [ "$sitemap_rc" -ne 0 ]; then
        sleep "$((sitemap_try * 2))"
      elif [ "$sitemap_code" = "500" ] || [ "$sitemap_code" = "502" ] \
        || [ "$sitemap_code" = "503" ] || [ "$sitemap_code" = "504" ]; then
        sleep "$((sitemap_try * 2))"
      else
        break
      fi
    fi
    sitemap_try=$((sitemap_try + 1))
  done
  if [ "$sitemap_ok" -ne 1 ]; then
    printf 'error: failed to fetch %s (HTTP %s)\n' "$sitemap_url" "${sitemap_code:-?}" >&2
    sed -n '1,3p' "$OUTDIR/sitemap.err" >&2
    exit 2
  fi
  sed -n 's#.*<loc>\([^<]*\)</loc>.*#\1#p' "$OUTDIR/sitemap.xml" \
    | tr -d '\r' | LC_ALL=C sort -u > "$OUTDIR/sitemap.urls"
  sitemap_count="$(count_lines "$OUTDIR/sitemap.urls")"
  if [ "$sitemap_count" -eq 0 ]; then
    printf 'error: no <loc> URLs found in %s\n' "$sitemap_url" >&2
    exit 2
  fi

  idx=0
  : > "$OUTDIR/jobs.tsv"
  while IFS= read -r url; do
    if ! path="$(url_path "$url")"; then
      printf 'error: sitemap URL outside %s: %s\n' "$BASE_URL" "$url" >&2
      exit 2
    fi
    mdpath="$(markdown_path_for "$path")"
    idx=$((idx + 1))
    printf '%s\t%s\t%s\n' "$idx" "$url" "$mdpath" >> "$OUTDIR/jobs.tsv"
  done < "$OUTDIR/sitemap.urls"

  if ! {
    while IFS=$'\t' read -r j_idx j_url j_md; do
      printf '%s\0%s\0%s\0' "$j_idx" "$j_url" "$j_md"
    done < "$OUTDIR/jobs.tsv" | xargs -0 -n 3 -P "$JOBS" bash "$SELF" --fetch-one "$OUTDIR"
  }; then
    printf 'error: fetch worker failed\n' >&2
    exit 2
  fi

  meta_count=0
  for meta_file in "$OUTDIR"/*.meta; do
    [ -e "$meta_file" ] || continue
    meta_count=$((meta_count + 1))
  done
  if [ "$meta_count" -ne "$sitemap_count" ]; then
    printf 'error: expected %s fetch results, got %s\n' "$sitemap_count" "$meta_count" >&2
    exit 2
  fi
  cat "$OUTDIR"/*.meta | LC_ALL=C sort -k1,1 > "$OUTDIR/live_results.tsv"

  if [ "$UPDATE" -eq 1 ]; then
    ok_count="$(awk -F '\t' '$2 == "ok" {c++} END {print c+0}' "$OUTDIR/live_results.tsv")"
    if [ "$ok_count" -eq 0 ]; then
      printf 'error: no markdown pages fetched; refusing to update manifest\n' >&2
      exit 1
    fi
    err_lines="$(awk -F '\t' '$2 == "error" {print $1 "  " $6}' "$OUTDIR/live_results.tsv")"
    if [ -n "$err_lines" ]; then
      printf 'error: fetch failures; manifest not updated:\n%s\n' "$err_lines" >&2
      exit 1
    fi
    if [ "$ALLOW_MISSING" -eq 0 ]; then
      lost="$(awk -F '\t' '
        FILENAME == ARGV[1] { if ($2 != "-") old_hash[$1] = 1; next }
        $2 == "no_md" && ($1 in old_hash) { print $1 }
      ' "$OUTDIR/old.rows" "$OUTDIR/live_results.tsv" | LC_ALL=C sort)"
      if [ -n "$lost" ]; then
        printf 'error: markdown endpoint disappeared for previously hashed pages:\n%s\n' "$lost" >&2
        printf 'refusing to replace hashes with "-" (use --allow-missing to accept)\n' >&2
        exit 1
      fi
    fi
    manifest_dir="$(dirname "$MANIFEST")"
    TMP_MANIFEST="$(mktemp "$manifest_dir/.docs-manifest.XXXXXX")" || {
      printf 'error: could not create temporary manifest in %s\n' "$manifest_dir" >&2
      exit 2
    }
    {
      printf '# kode-docs-manifest v1\n'
      printf '# Site: %s\n' "$BASE_URL"
      printf '# Refresh: bash scripts/check-docs.sh --update\n'
      printf '# Fields (tab-separated): url  sha256  bytes  source\n'
      printf '#   url:    sitemap URL, sorted bytewise (LC_ALL=C)\n'
      printf '#   sha256: SHA-256 of the markdown body, or "-" when no .md endpoint exists\n'
      printf '#   bytes:  markdown body size in bytes, or 0 when unhashable\n'
      printf '#   source: markdown endpoint path (e.g. /sdk/kode.md), or "-" when unhashable\n'
      while IFS=$'\t' read -r url st sha bytes src detail; do
        case "$st" in
          ok) printf '%s\t%s\t%s\t%s\n' "$url" "$sha" "$bytes" "$src" ;;
          no_md) printf '%s\t-\t0\t-\n' "$url" ;;
          *)
            printf 'error: unexpected fetch status for %s: %s\n' "$url" "$st" >&2
            exit 1
            ;;
        esac
      done < "$OUTDIR/live_results.tsv"
    } > "$TMP_MANIFEST"
    chmod 644 "$TMP_MANIFEST"
    if ! mv "$TMP_MANIFEST" "$MANIFEST"; then
      printf 'error: could not write manifest %s\n' "$MANIFEST" >&2
      exit 1
    fi
    TMP_MANIFEST=""
    unhashable="$(awk -F '\t' '$2 == "no_md" {c++} END {print c+0}' "$OUTDIR/live_results.tsv")"
    printf 'Updated %s\n' "$MANIFEST"
    printf '  sitemap URLs: %s\n' "$sitemap_count"
    printf '  hashed pages: %s\n' "$ok_count"
    printf '  unhashable (no .md endpoint): %s\n' "$unhashable"
    if [ "$unhashable" -gt 0 ]; then
      awk -F '\t' '$2 == "no_md" {printf "    %s  (%s)\n", $1, $6}' "$OUTDIR/live_results.tsv" \
        | LC_ALL=C sort
    fi
    exit 0
  fi

  : > "$OUTDIR/changed.tsv"
  : > "$OUTDIR/failed.tsv"
  : > "$OUTDIR/new.tsv"
  : > "$OUTDIR/removed.tsv"
  : > "$OUTDIR/skipped.tsv"
  awk -F '\t' -v out="$OUTDIR" '
    FILENAME == ARGV[1] {
      old_sha[$1] = $2
      old_bytes[$1] = $3
      old_src[$1] = $4
      old_present[$1] = 1
      next
    }
    {
      u = $1; st = $2; sha = $3; bytes = $4; src = $5; detail = $6
      seen[u] = 1
      if (!(u in old_present)) {
        print u "\t" st "\t" sha "\t" bytes "\t" src "\t" detail >> (out "/new.tsv")
        next
      }
      if (old_sha[u] == "-") {
        if (st == "ok") {
          print u "\t-\t" sha "\t0\t" bytes "\t" src >> (out "/changed.tsv")
        } else if (st == "no_md") {
          print u "\t" detail >> (out "/skipped.tsv")
        } else {
          print u "\t" st "\t" detail >> (out "/failed.tsv")
        }
      } else if (st == "ok") {
        if (sha != old_sha[u]) {
          print u "\t" old_sha[u] "\t" sha "\t" old_bytes[u] "\t" bytes "\t" src >> (out "/changed.tsv")
        }
      } else if (st == "no_md") {
        print u "\tno_md\t" detail >> (out "/failed.tsv")
      } else {
        print u "\t" st "\t" detail >> (out "/failed.tsv")
      }
    }
    END {
      for (u in old_present) {
        if (!(u in seen)) {
          print u "\t" old_src[u] "\t" old_sha[u] >> (out "/removed.tsv")
        }
      }
    }
  ' "$OUTDIR/old.rows" "$OUTDIR/live_results.tsv"

  changed_count="$(count_lines "$OUTDIR/changed.tsv")"
  failed_count="$(count_lines "$OUTDIR/failed.tsv")"
  new_count="$(count_lines "$OUTDIR/new.tsv")"
  removed_count="$(count_lines "$OUTDIR/removed.tsv")"
  skipped_count="$(count_lines "$OUTDIR/skipped.tsv")"
  drift=$((changed_count + new_count + removed_count + failed_count))

  manifest_total="$(count_lines "$OUTDIR/old.rows")"
  manifest_hashed="$(awk -F '\t' '$2 != "-" {c++} END {print c+0}' "$OUTDIR/old.rows")"
  manifest_unhashable=$((manifest_total - manifest_hashed))
  ok_count="$(awk -F '\t' '$2 == "ok" {c++} END {print c+0}' "$OUTDIR/live_results.tsv")"

  say "Docs check"
  printf 'Manifest: %s\n' "$MANIFEST"
  printf 'Sitemap:  %s/sitemap.xml (%s URLs)\n' "$BASE_URL" "$sitemap_count"

  if [ "$changed_count" -gt 0 ]; then
    printf '\nChanged (%s):\n' "$changed_count"
    LC_ALL=C sort -k1,1 "$OUTDIR/changed.tsv" \
      | while IFS=$'\t' read -r u old_sha new_sha old_bytes new_bytes src; do
          if [ "$old_sha" = "-" ]; then
            printf '  %s  now has .md (%s..., %s bytes)  [%s]\n' \
              "$(display_url "$u")" "${new_sha:0:12}" "$new_bytes" "$src"
          else
            printf '  %s  %s... -> %s...  (%s -> %s bytes)  [%s]\n' \
              "$(display_url "$u")" "${old_sha:0:12}" "${new_sha:0:12}" \
              "$old_bytes" "$new_bytes" "$src"
          fi
        done
  fi

  if [ "$failed_count" -gt 0 ]; then
    printf '\nMissing/failed fetches (%s):\n' "$failed_count"
    LC_ALL=C sort -k1,1 "$OUTDIR/failed.tsv" \
      | while IFS=$'\t' read -r u st detail; do
          printf '  %s  %s: %s\n' "$(display_url "$u")" "$st" "$detail"
        done
  fi

  if [ "$new_count" -gt 0 ]; then
    printf '\nNew sitemap URLs not in manifest (%s):\n' "$new_count"
    LC_ALL=C sort -k1,1 "$OUTDIR/new.tsv" \
      | while IFS=$'\t' read -r u st sha bytes src detail; do
          case "$st" in
            ok) printf '  %s  markdown %s... (%s bytes)  [%s]\n' \
                  "$(display_url "$u")" "${sha:0:12}" "$bytes" "$src" ;;
            no_md) printf '  %s  no .md endpoint (%s)\n' "$(display_url "$u")" "$detail" ;;
            *) printf '  %s  fetch failed (%s)\n' "$(display_url "$u")" "$detail" ;;
          esac
        done
  fi

  if [ "$removed_count" -gt 0 ]; then
    printf '\nRemoved sitemap URLs (%s):\n' "$removed_count"
    LC_ALL=C sort -k1,1 "$OUTDIR/removed.tsv" \
      | while IFS=$'\t' read -r u src old_sha; do
          if [ "$src" = "-" ]; then
            printf '  %s  (was unhashable)\n' "$(display_url "$u")"
          else
            printf '  %s  (was %s)\n' "$(display_url "$u")" "$src"
          fi
        done
  fi

  if [ "$skipped_count" -gt 0 ]; then
    printf '\nUnhashable pages with no .md endpoint (unchanged, %s):\n' "$skipped_count"
    LC_ALL=C sort -k1,1 "$OUTDIR/skipped.tsv" \
      | while IFS=$'\t' read -r u detail; do
          printf '  %s  (%s)\n' "$(display_url "$u")" "$detail"
        done
  fi

  printf '\nSummary:\n'
  printf '  sitemap URLs:       %s\n' "$sitemap_count"
  printf '  manifest URLs:      %s (%s hashed, %s without .md)\n' \
    "$manifest_total" "$manifest_hashed" "$manifest_unhashable"
  printf '  live .md pages:     %s\n' "$ok_count"
  printf '  changed:            %s\n' "$changed_count"
  printf '  new:                %s\n' "$new_count"
  printf '  removed:            %s\n' "$removed_count"
  printf '  missing/failed:     %s\n' "$failed_count"
  if [ "$drift" -eq 0 ]; then
    printf '  result:             OK\n'
    exit 0
  fi
  printf '  result:             DRIFT (%s item(s))\n' "$drift"
  exit 1
}

if [ "${1:-}" = "--fetch-one" ]; then
  if [ "$#" -ne 5 ]; then
    printf 'error: internal --fetch-one requires 4 arguments\n' >&2
    exit 2
  fi
  fetch_one "$2" "$3" "$4" "$5"
  exit $?
fi

main "$@"
