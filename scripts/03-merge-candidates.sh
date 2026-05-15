#!/usr/bin/env bash
# Merge raw/org_*.json + raw/topic_*.json into candidates.json.
# Filters: pushed >= CUTOFF, not fork (except allowlist), Cardano-keyword fallback for missing-language repos.
set -u
HERE="$(cd "$(dirname "$0")/.." && pwd)"
cd "$HERE"
CUTOFF="${CUTOFF:?CUTOFF (e.g. 2025-11-14) required}"
ALLOW_FORKS_JSON="${ALLOW_FORKS_JSON:-[\"lambdasistemi/amaru\", \"lambdasistemi/cabal\"]}"

{
  for f in raw/org_*.json; do
    [[ -s "$f" ]] || continue
    jq -c '.[] | {
      full_name: ((.owner.login) + "/" + .name),
      owner: .owner.login,
      name: .name,
      description: (.description // ""),
      language: (.primaryLanguage.name // null),
      stars: (.stargazerCount // 0),
      pushed_at: .pushedAt,
      is_fork: (.isFork // false),
      license: (.licenseInfo.spdxId // .licenseInfo.name // null),
      url: .url,
      source: "org-enum"
    }' "$f"
  done
  for f in raw/topic_*.json; do
    [[ -s "$f" ]] || continue
    jq -c '.[] | {
      full_name: .fullName,
      owner: .owner.login,
      name: .name,
      description: (.description // ""),
      language: .language,
      stars: (.stargazersCount // 0),
      pushed_at: .updatedAt,
      is_fork: (.isFork // false),
      license: (.license.key // .license.name // null),
      url: .url,
      source: "topic-search"
    }' "$f"
  done
} | jq -s \
    --arg cutoff "${CUTOFF}T00:00:00Z" \
    --argjson allow_forks "$ALLOW_FORKS_JSON" '
      group_by(.full_name | ascii_downcase)
      | map(
          (.[0] as $first |
           if (map(.source) | unique | length) > 1 then $first + {source: "both"}
           else $first end)
        )
      | map(select(.pushed_at != null and .pushed_at >= $cutoff))
      | map(select(.is_fork == false or (.full_name as $fn | $allow_forks | any(. == $fn))))
      | map(select(
          .language != null or
          (.description | ascii_downcase | test("cardano|plutus|aiken|mithril|ouroboros|hydra|amaru|midnight"))
        ))
      | sort_by(.pushed_at) | reverse
    ' > candidates.json

echo "Total active candidates: $(jq 'length' candidates.json)"
