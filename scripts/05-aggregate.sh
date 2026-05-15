#!/usr/bin/env bash
# Build data/projects.json, data/projects.csv, data/summary.md from classified.ndjson.
set -u
HERE="$(cd "$(dirname "$0")/.." && pwd)"
cd "$HERE"
mkdir -p data

PJ="data/projects.json"
PC="data/projects.csv"
SM="data/summary.md"
CUTOFF="${CUTOFF:-2025-11-14}"

jq -s 'sort_by(.pushed_at) | reverse' classified.ndjson > "$PJ"
TOTAL=$(jq 'length' "$PJ")
echo "[aggregate] $TOTAL projects -> $PJ"

# --- CSV ---------------------------------------------------------------------
{
  echo "full_name,owner,language,stars,pushed_at,license,ci,cd,onchain_stack,offchain_sdk,chain_access,nix_flake,dockerfile,is_fork,url,description"
  jq -r '.[] | [
    .full_name, .owner, (.language // ""), .stars, .pushed_at, (.license // ""),
    .ci, .cd, .onchain_stack, .offchain_sdk, .chain_access,
    .nix_flake, .dockerfile, .is_fork, .url,
    (.description // "" | gsub("[\\n\\r]"; " ") | gsub("\""; "\"\""))
  ] | @csv' "$PJ"
} > "$PC"
echo "[aggregate] $(($(wc -l < "$PC") - 1)) rows -> $PC"

# --- Summary stats ----------------------------------------------------------
{
  echo "# Cardano projects survey — summary"
  echo
  echo "- **Generated:** $(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "- **Cutoff:** pushed >= ${CUTOFF}"
  echo "- **Source:** GitHub via \`gh\` CLI (org enumeration + topic search)"
  echo "- **Filter:** not archived, non-fork (except allowlist)"
  echo
  echo "## Totals"
  echo
  echo "- Active projects: $TOTAL"
  echo "- Distinct owners: $(jq -r '.[] | .owner' "$PJ" | sort -u | wc -l)"
  echo

  emit_table() {
    local title="$1" hdr="$2" expr="$3" limit="${4:-25}"
    echo "## $title"
    echo
    echo "| $hdr | Count |"
    echo "|------|-------|"
    jq -r "$expr" "$PJ" | sort | uniq -c | sort -rn | head -"$limit" \
      | awk '{n=$1; $1=""; sub(/^ /,""); printf "| %s | %d |\n", $0, n}'
    echo
  }

  emit_table "Language distribution" "Language" '.[] | (.language // "(none)")'
  emit_table "CI provider" "CI" '.[] | .ci'
  emit_table "CD / release pipeline" "CD" '.[] | .cd'
  emit_table "On-chain stack" "Stack" '.[] | .onchain_stack'
  emit_table "Off-chain SDK mentions (README fingerprint)" "SDK" \
    '.[] | .offchain_sdk | split(",") | .[] | select(. != "")'
  emit_table "Chain access fingerprint (README)" "Method" \
    '.[] | .chain_access | split(",") | .[] | select(. != "")'
  emit_table "License (raw — both gh API encodings appear)" "License" \
    '.[] | (.license // "(none)")' 15
  emit_table "Owners by active-repo count" "Owner" '.[] | .owner' 25

  echo "## Top 30 by stars"
  echo
  echo "| Project | Lang | Stars | Pushed |"
  echo "|---------|------|-------|--------|"
  jq -r 'sort_by(.stars) | reverse | .[:30] | .[] |
    "| \(.full_name) | \(.language // "?") | \(.stars) | \(.pushed_at[:10]) |"' "$PJ"
  echo
  echo "## Top 30 most recent pushes"
  echo
  echo "| Project | Lang | Stars | Pushed |"
  echo "|---------|------|-------|--------|"
  jq -r '.[:30] | .[] |
    "| \(.full_name) | \(.language // "?") | \(.stars) | \(.pushed_at[:10]) |"' "$PJ"
  echo
  echo "## Nix-using projects (flake.nix at root)"
  echo
  echo "Total: $(jq '[.[] | select(.nix_flake)] | length' "$PJ")"
  echo
  echo "## Cross-tab: chain access × top languages"
  echo
  echo "| Method | Top languages |"
  echo "|--------|---------------|"
  for method in blockfrost ogmios kupo koios maestro pallas oura dolos n2c n2n; do
    langs=$(jq -r --arg m "$method" '.[] | select(.chain_access | split(",") | any(. == $m)) | (.language // "?")' "$PJ" \
      | sort | uniq -c | sort -rn | head -3 \
      | awk '{printf "%s(%d), ", $2, $1}')
    echo "| $method | $langs |"
  done
} > "$SM"

echo "[aggregate] summary -> $SM ($(wc -l < "$SM") lines)"
