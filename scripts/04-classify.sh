#!/usr/bin/env bash
# Classify every candidate in candidates.json via classify-one.sh.
# Parallelism via xargs -P. Auto-retries missing repos.
set -u
HERE="$(cd "$(dirname "$0")/.." && pwd)"
cd "$HERE"

PAR="${PAR:-12}"
INPUT="${INPUT:-candidates.json}"
NDJSON="${NDJSON:-classified.ndjson}"
ERR="${ERR:-classified.err}"

jq -r '.[] | .full_name' "$INPUT" > .full_names.txt
total=$(wc -l < .full_names.txt)
echo "[classify] classifying $total repos with -P $PAR" >&2

> "$NDJSON"; > "$ERR"
xargs -I{} -P "$PAR" -n 1 bash -c \
  "\"$HERE/scripts/classify-one.sh\" \"\$1\" 2>>\"$HERE/$ERR\"" _ {} \
  < .full_names.txt >> "$NDJSON" \
  || true

# Retry missing
jq -r '.full_name' "$NDJSON" 2>/dev/null | sort > .done.txt
sort .full_names.txt > .all.txt
comm -23 .all.txt .done.txt > .missing.txt
missing=$(wc -l < .missing.txt)
if [[ "$missing" -gt 0 ]]; then
  echo "[classify] retrying $missing missing repos sequentially" >&2
  while IFS= read -r r; do
    "$HERE/scripts/classify-one.sh" "$r" 2>>"$ERR" >> "$NDJSON"
  done < .missing.txt
fi

# Dedupe (last occurrence wins)
jq -s 'unique_by(.full_name)' "$NDJSON" > "${NDJSON%.ndjson}.dedup.json"
jq -c '.[]' "${NDJSON%.ndjson}.dedup.json" > "$NDJSON"
final=$(wc -l < "$NDJSON")
echo "[classify] $final / $total classified ($(($(wc -l < "$ERR"))) error lines)" >&2

rm -f .full_names.txt .done.txt .all.txt .missing.txt
