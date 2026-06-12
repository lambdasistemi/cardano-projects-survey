# Repository Agent Guide

## What this repo is

`cardano-projects-survey` is a **dataset plus the shell pipeline that builds
it**. The pipeline (`update.sh` driving `scripts/01`–`scripts/05`) discovers
active Cardano repositories on GitHub through two channels — org enumeration
(`orgs.txt`) and topic search (`topics.txt`) — then classifies each repo by
language, CI/CD, on-chain stack, off-chain SDK, chain-access method, and
license. The published snapshot lives in `data/` (`projects.json`,
`projects.csv`, `summary.md`). There is no service, binary, or library here:
everything runs in place with `bash`, the GitHub CLI (`gh`), and `jq`.

## How to work here

- **Prerequisites:** `bash`, an authenticated `gh` (`gh auth status`), and `jq`.
- **Refresh the dataset:** `./update.sh` (full run; `CUTOFF` defaults to 180
  days ago, `PAR` to 12). Variants: `CUTOFF=YYYY-MM-DD ./update.sh`,
  `PAR=20 ./update.sh`, `SKIP_FETCH=1 ./update.sh` (reuse cached `raw/`).
- **No build, no tests:** there is nothing to compile and no test suite. The
  "test" is the calibration check described in `skills/cardano-survey-update`
  (a known-active org such as `lambdasistemi` must land at 40+ repos).
- **Query the data:** `jq` over `data/projects.json`, or read `data/summary.md`.
- **What to commit:** only `data/`, `orgs.txt`, `topics.txt`, the scripts, and
  docs. Never commit `raw/`, `candidates.json`, or `classified.*` — they are
  gitignored intermediates.

## Skills

Activatable procedures live under `skills/`. Load the one whose description
matches your task:

- `skills/cardano-projects-survey-guide/` — orientation: repository map, how the
  pipeline fits together, the record schema, `jq` query recipes, and where to
  find the answer to common user questions about the dataset.
- `skills/cardano-survey-update/` — the operational playbook for **refreshing**
  the dataset: environment checks, scope edits, running the pipeline,
  calibration anchors, and commit discipline.

For a human-facing overview, start at [README.md](README.md).
