---
name: cardano-projects-survey-guide
description: >-
  Orientation guide for the cardano-projects-survey repository — a bash + gh +
  jq pipeline that snapshots active Cardano repos on GitHub and classifies them
  by language, CI/CD, on-chain stack, off-chain SDK, chain-access method, and
  license. Load this when a task mentions cardano-projects-survey, the survey
  dataset, data/projects.json, data/projects.csv, data/summary.md, the
  classification axes, orgs.txt, topics.txt, update.sh, scripts/01-enumerate-orgs.sh
  through scripts/05-aggregate.sh, scripts/classify-one.sh, candidates.json,
  classified.ndjson, the escrow code-pointer recipe (recipes/escrow.md), or when
  a user asks "which Cardano projects use X", "how many repos use Aiken / Mesh /
  Blockfrost", "how is this dataset built", or "where does the survey data come
  from". To actually refresh the dataset, load skills/cardano-survey-update
  instead — this guide is for understanding and querying what is already here.
---

# cardano-projects-survey — repository guide

This repo publishes a periodically-regenerated **dataset** of active Cardano
work on GitHub, plus the shell pipeline that builds it. It is data + scripts,
not a deployable service: there is no build artifact, server, or library to
install. Everything runs in place with `bash`, the GitHub CLI (`gh`), and `jq`.

## Repository map

| Path | Purpose |
|------|---------|
| `update.sh` | Orchestrator. Runs the five pipeline stages in order; honours `CUTOFF`, `PAR`, `SKIP_FETCH`. |
| `scripts/01-enumerate-orgs.sh` | Discovery channel 1: `gh repo list` for every org in `orgs.txt` → `raw/org_<owner>.json`. |
| `scripts/02-search-topics.sh` | Discovery channel 2: `gh search repos --topic` for every topic in `topics.txt` → `raw/topic_<topic>.json`. |
| `scripts/03-merge-candidates.sh` | Union + dedupe both channels, filter by `CUTOFF` / non-fork / Cardano-keyword → `candidates.json`. |
| `scripts/04-classify.sh` | Fan out `classify-one.sh` over candidates (xargs `-P`), retry misses, dedupe → `classified.ndjson`. |
| `scripts/classify-one.sh` | Per-repo classifier. `gh api` against the default branch; derives every classification axis. |
| `scripts/05-aggregate.sh` | Build the published artifacts → `data/projects.json`, `data/projects.csv`, `data/summary.md`. |
| `orgs.txt` | Input: GitHub orgs to enumerate (one per line, `#` comments). |
| `topics.txt` | Input: GitHub topics to search. |
| `data/projects.json` | Output: full classified set (one object per repo). |
| `data/projects.csv` | Output: flat table, same fields. |
| `data/summary.md` | Output: distributions, top-by-stars, top-by-recency, cross-tabs. |
| `recipes/escrow.md` | A research deliverable: curated, SHA-pinned code pointers for building a 2-party time-locked escrow across stacks (Aiken, PlutusTx, Scalus, OpShin, Mesh/Evolution/Blaze, PyCardano, bloxbean, Pallas, cardano-api). |
| `skills/cardano-survey-update/` | The operational playbook for refreshing the dataset. |
| `LICENSE` | Apache-2.0 for code; data under CC-BY-4.0 (see README License section). |

Intermediates (`raw/`, `candidates.json`, `classified.ndjson`,
`classified.dedup.json`, `classified.err`, `.full_names.txt` and friends) are
**gitignored** — only `data/`, the scripts, and the input lists are tracked.

## Build, test, run

There is no compile step and no test suite. The only executable workflow is the
refresh pipeline:

```bash
gh auth status            # gh MUST be authenticated; jq MUST be on PATH
./update.sh               # full refresh: cutoff = 180 days ago, PAR = 12
CUTOFF=2025-09-01 ./update.sh   # custom activity window
PAR=20 ./update.sh              # more classifier parallelism (watch gh api rate_limit)
SKIP_FETCH=1 ./update.sh        # reuse cached raw/, re-classify + re-aggregate only
```

Individual stages can be run directly (they read/write the same intermediates):
`bash scripts/03-merge-candidates.sh`, etc. Stages 02 and 03 require `CUTOFF` in
the environment. For the full refresh procedure, calibration anchors, and commit
discipline, load `skills/cardano-survey-update`.

## Navigating the code

- **Entry point:** `update.sh` → stages 01→05. Read it first; it is the table of
  contents for the whole pipeline.
- **Where classification logic lives:** `scripts/classify-one.sh`. Each axis has
  its own clearly-commented block — CI, CD/release fingerprint, on-chain stack,
  off-chain SDK, chain access. The SDK and chain-access lists are literal `for`
  loops over keyword arrays; to see exactly what is detected, read those arrays,
  not the README summary.
- **Where the published shape is defined:** `scripts/05-aggregate.sh` builds the
  CSV header and the `summary.md` tables. The JSON is just `classified.ndjson`
  sorted by `pushed_at`.
- **Discovery scope:** `orgs.txt` + `topics.txt` are the inputs; the merge filter
  (`CUTOFF`, non-fork allowlist `ALLOW_FORKS_JSON`, Cardano-keyword fallback) is
  in `scripts/03-merge-candidates.sh`.

### Record schema (`data/projects.json`)

Each object has: `full_name`, `owner`, `name`, `description`, `language`,
`stars`, `pushed_at`, `is_fork`, `license`, `url`, `source` (`org-enum` /
`topic-search` / `both`), `ci`, `cd`, `workflows` (array), `onchain_stack`,
`offchain_sdk` (comma-joined string), `chain_access` (comma-joined string),
`nix_flake` (bool), `dockerfile` (bool). `data/projects.csv` carries the same
fields, flattened.

## Using the dataset

Query the JSON with `jq` (examples that work against the current snapshot):

```bash
# How many active projects, and by owner
jq 'length' data/projects.json
jq -r '.[].owner' data/projects.json | sort | uniq -c | sort -rn | head

# All Aiken on-chain repos
jq -r '.[] | select(.onchain_stack | test("aiken")) | .full_name' data/projects.json

# Repos whose README fingerprints a given SDK or chain-access method
jq -r '.[] | select(.offchain_sdk | test("meshsdk")) | .full_name' data/projects.json
jq -r '.[] | select(.chain_access | split(",") | any(. == "blockfrost")) | .full_name' data/projects.json
```

For human-readable distributions and the top-by-stars / top-by-recency tables,
read `data/summary.md` directly — it is regenerated on every refresh.

For "how do I implement an escrow on Cardano in stack X", read
`recipes/escrow.md`: it is a curated set of commit-pinned permalinks into
production / canonical code, organised by escrow concern and by stack.

## Answering questions

| User asks… | Answer from… |
|------------|--------------|
| "What is this repo / what does it track?" | README "What is this" + "Scope". |
| "How is the dataset built / where does the data come from?" | README "Architecture" diagram + the 5-stage pipeline list; `update.sh`. |
| "How is field X classified / what does `cd=release-please` mean?" | README "Classification axes" table; ground-truth in `scripts/classify-one.sh`. |
| "How many repos use Aiken / Mesh / Blockfrost / Nix?" | `jq` over `data/projects.json`, or the matching table in `data/summary.md`. |
| "Which are the biggest / most recently active projects?" | `data/summary.md` top-30 tables. |
| "Is repo Y in the survey, and how is it classified?" | `jq '.[] \| select(.full_name=="owner/y")' data/projects.json`. |
| "How do I refresh / add an org or topic?" | `skills/cardano-survey-update`; edit `orgs.txt` / `topics.txt`, run `./update.sh`. |
| "How do I build an escrow in stack X?" | `recipes/escrow.md`. |

**Honesty caveats to carry into any answer:** the `offchain_sdk` and
`chain_access` fields are a **README-only floor** — a repo that uses Blockfrost
but does not mention it in its README is not flagged. `stars` is never a filter;
the activity window (`CUTOFF`) is the only liveness gate. The `license` field
has duplicate raw encodings (`mit` vs `MIT License`) because the two `gh`
endpoints return different shapes. On-chain detection inspects only root-level
files and the first `.cabal`, so nested or multi-package projects can slip
through. Present the data as "this snapshot, with these known floors", not as
ground truth.
