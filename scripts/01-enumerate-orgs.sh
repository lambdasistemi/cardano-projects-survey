#!/usr/bin/env bash
# Enumerate non-archived repos for every org listed in orgs.txt.
# Writes raw/org_<owner>.json per org.
set -u
HERE="$(cd "$(dirname "$0")/.." && pwd)"
mkdir -p "$HERE/raw"
while IFS= read -r org; do
  [[ -z "$org" || "$org" == "#"* ]] && continue
  out="$HERE/raw/org_${org}.json"
  echo "[orgs] $org -> ${out#$HERE/}" >&2
  gh repo list "$org" --limit 200 --no-archived \
    --json name,owner,description,primaryLanguage,stargazerCount,pushedAt,isFork,isArchived,languages,licenseInfo,url \
    2>/dev/null > "$out" || echo "[orgs] (skip $org)" >&2
done < "$HERE/orgs.txt"
