#!/usr/bin/env bash
# Classify one repo. Input: full_name (owner/repo). Output: one JSON line.
# Reads candidates.json to look up cached metadata; calls gh api for content.

set -uo pipefail

full="${1:?owner/repo required}"
owner="${full%%/*}"
repo="${full##*/}"
HERE="$(cd "$(dirname "$0")/.." && pwd)"
candidates="${CANDIDATES_FILE:-$HERE/candidates.json}"

# Pull cached metadata
meta=$(jq -c --arg fn "$full" '.[] | select(.full_name == $fn)' "$candidates")
[[ -z "$meta" ]] && { echo "{\"full_name\":\"$full\",\"error\":\"no-meta\"}"; exit 0; }

# --- Root contents -----------------------------------------------------------
# Helper: fetch repo contents, validate JSON shape, then apply jq filter.
_api_array() {
  local body
  body=$(gh api "$1" 2>/dev/null) || { echo "[]"; return; }
  jq -e 'type == "array"' <<< "$body" >/dev/null 2>&1 || { echo "[]"; return; }
  jq -c "$2" <<< "$body" 2>/dev/null || echo "[]"
}

root=$(_api_array "repos/$full/contents" '[.[] | select(.type=="file") | .name]')
has() { jq -e --arg f "$1" 'any(. == $f)' <<< "$root" >/dev/null 2>&1; }
has_glob() { jq -e --arg f "$1" 'any(test($f; "i"))' <<< "$root" >/dev/null 2>&1; }

# --- CI ---------------------------------------------------------------------
ci="none"
dirs=$(_api_array "repos/$full/contents" '[.[] | select(.type=="dir") | .name]')
has_github_dir=$(jq -e 'any(. == ".github")' <<< "$dirs" >/dev/null 2>&1 && echo true || echo false)
if [[ "$has_github_dir" == "true" ]]; then
  wf=$(_api_array "repos/$full/contents/.github/workflows" '[.[] | .name]')
  wf_count=$(jq 'length' <<< "$wf" 2>/dev/null || echo 0)
  if [[ "$wf_count" -gt 0 ]]; then
    ci="github-actions"
  fi
else
  wf="[]"; wf_count=0
fi

# Buildkite / CircleCI / GitLab CI
has ".buildkite" 2>/dev/null && ci="buildkite"
has ".circleci" 2>/dev/null && ci="$ci+circleci"
has ".gitlab-ci.yml" 2>/dev/null && ci="$ci+gitlab-ci"

# --- CD / Release fingerprint -----------------------------------------------
cd_kind="none"
if [[ "$wf_count" -gt 0 ]]; then
  wf_names=$(jq -r '.[]' <<< "$wf" | tr '\n' ' ')
  case "$wf_names" in
    *release-please*) cd_kind="release-please" ;;
    *release*)        cd_kind="gh-release-workflow" ;;
    *publish*)        cd_kind="publish-workflow" ;;
    *deploy*)         cd_kind="deploy-workflow" ;;
    *docker*)         cd_kind="docker-image" ;;
    *cachix*)         cd_kind="nix-cachix" ;;
  esac
fi
has "release-please-config.json" && cd_kind="release-please"
has "flake.nix" && nix_flake="true" || nix_flake="false"
has "Dockerfile" && dockerfile="true" || dockerfile="false"

# --- On-chain stack ---------------------------------------------------------
onchain="none"
has "aiken.toml" && onchain="aiken"
has "plutus.json" && onchain="${onchain}+plutus-blueprint"
# Look for OpShin / Plutus / Scalus / Helios indicators
if [[ "$onchain" == "none" ]]; then
  pkgs="$root"
  jq -e 'any(test("\\.cabal$"))' <<< "$pkgs" >/dev/null 2>&1 && {
    # Pull cabal file to check for plutus-tx
    cabal_name=$(jq -r '.[] | select(test("\\.cabal$"))' <<< "$pkgs" | head -1)
    [[ -n "$cabal_name" ]] && cabal_body=$(gh api "repos/$full/contents/$cabal_name" --jq '.content' 2>/dev/null | base64 -d 2>/dev/null || echo "")
    grep -qE "plutus-tx|plutus-ledger" <<< "$cabal_body" 2>/dev/null && onchain="plutus-tx"
    grep -qE "scalus" <<< "$cabal_body" 2>/dev/null && onchain="scalus"
  }
fi

# --- Off-chain SDK / chain access (README + heuristics) ---------------------
readme_body=""
for cand in README.md readme.md README README.rst readme.rst README.MD; do
  if has "$cand"; then
    readme_body=$(gh api "repos/$full/contents/$cand" --jq '.content' 2>/dev/null | base64 -d 2>/dev/null || echo "")
    break
  fi
done

# normalize: lowercase, strip newlines
rb_norm=$(tr '[:upper:]' '[:lower:]' <<< "$readme_body" | tr '\n' ' ')

sdk=""
for s in "@meshsdk" "meshsdk" "@lucid-evolution" "lucid-evolution" "evolution-sdk" "pycardano" "cardano-client-lib" "lucid-cardano" "translucent" "cardano-serialization-lib" "cardano-multiplatform-lib" "ouroboros-network" "pallas-cardano" "blaze-cardano" "blaze-sdk"; do
  case "$rb_norm" in
    *"$s"*) sdk="${sdk:+$sdk,}$s" ;;
  esac
done

chain_access=""
for s in "blockfrost" "ogmios" "kupo" "koios" "maestro" "carp" "dolos" "oura" "pallas"; do
  case "$rb_norm" in
    *"$s"*) chain_access="${chain_access:+$chain_access,}$s" ;;
  esac
done

# node-to-client / node-to-node
case "$rb_norm" in
  *"node-to-client"*|*"local node socket"*|*"cardano-node socket"*) chain_access="${chain_access:+$chain_access,}n2c" ;;
esac
case "$rb_norm" in
  *"node-to-node"*) chain_access="${chain_access:+$chain_access,}n2n" ;;
esac

# --- Build outputs -----------------------------------------------------------
jq -c -n \
  --argjson meta "$meta" \
  --arg ci "$ci" \
  --arg cd "$cd_kind" \
  --argjson wf "$wf" \
  --arg onchain "$onchain" \
  --arg sdk "$sdk" \
  --arg chain_access "$chain_access" \
  --arg nix_flake "$nix_flake" \
  --arg dockerfile "$dockerfile" \
  '$meta + {
    ci: $ci,
    cd: $cd,
    workflows: $wf,
    onchain_stack: $onchain,
    offchain_sdk: $sdk,
    chain_access: $chain_access,
    nix_flake: ($nix_flake == "true"),
    dockerfile: ($dockerfile == "true")
  }'
