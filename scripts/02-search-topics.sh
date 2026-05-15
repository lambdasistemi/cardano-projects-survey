#!/usr/bin/env bash
# Search GitHub by topic for repos updated since CUTOFF (env var) and not archived.
# Writes raw/topic_<topic>.json per topic.
set -u
HERE="$(cd "$(dirname "$0")/.." && pwd)"
CUTOFF="${CUTOFF:?CUTOFF (e.g. 2025-11-14) required}"
mkdir -p "$HERE/raw"
while IFS= read -r topic; do
  [[ -z "$topic" || "$topic" == "#"* ]] && continue
  out="$HERE/raw/topic_${topic}.json"
  echo "[topics] $topic >= $CUTOFF -> ${out#$HERE/}" >&2
  gh search repos --topic="$topic" --updated=">=$CUTOFF" --archived=false \
    --limit=500 --sort=updated \
    --json name,owner,description,language,stargazersCount,updatedAt,isFork,license,url,fullName \
    2>/dev/null > "$out" || echo "[topics] (skip $topic)" >&2
done < "$HERE/topics.txt"
