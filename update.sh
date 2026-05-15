#!/usr/bin/env bash
# Re-run the survey end-to-end.
#   CUTOFF=YYYY-MM-DD overrides the activity window (default: 180 days ago)
#   PAR=<n>           overrides classifier parallelism (default 12)
#   SKIP_FETCH=1      skip org-enum + topic-search (reuse raw/)
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
cd "$HERE"

CUTOFF="${CUTOFF:-$(date -u -d '180 days ago' +%Y-%m-%d 2>/dev/null || date -u -v -180d +%Y-%m-%d)}"
PAR="${PAR:-12}"
export CUTOFF PAR

echo "==> update.sh starting" >&2
echo "    cutoff: $CUTOFF" >&2
echo "    parallelism: $PAR" >&2
echo "    here: $HERE" >&2

# Sanity: gh authenticated
gh auth status >/dev/null 2>&1 || { echo "ERROR: gh is not authenticated. Run 'gh auth login' first." >&2; exit 1; }

if [[ "${SKIP_FETCH:-0}" != "1" ]]; then
  echo "==> 1/5 enumerate orgs" >&2
  bash "$HERE/scripts/01-enumerate-orgs.sh"
  echo "==> 2/5 search topics" >&2
  bash "$HERE/scripts/02-search-topics.sh"
else
  echo "==> 1-2/5 skipped (SKIP_FETCH=1)" >&2
fi

echo "==> 3/5 merge candidates" >&2
bash "$HERE/scripts/03-merge-candidates.sh"

echo "==> 4/5 classify (this is the slowest step)" >&2
bash "$HERE/scripts/04-classify.sh"

echo "==> 5/5 aggregate" >&2
bash "$HERE/scripts/05-aggregate.sh"

echo "==> done. data/ updated:" >&2
ls -la "$HERE/data/" >&2
