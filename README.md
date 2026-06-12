# cardano-projects-survey

Active Cardano repos on GitHub, classified by language, CI/CD, on-chain stack,
off-chain SDK, chain-access method, and license.

## What is this

A periodically-regenerated **snapshot** of GitHub repositories actively building
on Cardano, plus the shell pipeline that produces it. It is data and scripts —
there is no service, binary, or library to install; everything runs in place
with `bash`, the GitHub CLI (`gh`), and `jq`.

Repositories are discovered through two complementary channels and unioned:
**org enumeration** (every org listed in [`orgs.txt`](./orgs.txt), which catches
the long tail of serious, zero-star work) and **topic search** (`topic:<x>` for
each topic in [`topics.txt`](./topics.txt), which catches indie projects from
orgs not on the list). Each surviving repo is then classified along several axes
via `gh api` calls against its default branch.

The current snapshot lives in [`data/`](./data):

- [`data/projects.json`](./data/projects.json) — full classified set (one object per repo)
- [`data/projects.csv`](./data/projects.csv) — the same fields, flat table
- [`data/summary.md`](./data/summary.md) — distributions, top-by-stars, top-by-recency, cross-tabs

The off-chain-SDK and chain-access fields are a **README-only floor**: a repo
that uses Blockfrost but never names it in its README is not flagged. Treat the
data as "this snapshot, with these known floors", not as exhaustive ground truth
(see [Caveats](#caveats)).

## Architecture

`update.sh` orchestrates a five-stage pipeline. The two discovery channels feed
a merge/filter step, every candidate is classified one repo at a time, and the
results are aggregated into the published `data/` artifacts:

```mermaid
flowchart TD
    orgs["orgs.txt — orgs to enumerate"] --> s1["scripts/01-enumerate-orgs.sh"]
    topics["topics.txt — topics to search"] --> s2["scripts/02-search-topics.sh"]
    s1 --> raw["raw/org_*.json + raw/topic_*.json"]
    s2 --> raw
    raw --> s3["scripts/03-merge-candidates.sh<br/>union, dedupe, filter by CUTOFF / non-fork"]
    s3 --> cand["candidates.json"]
    cand --> s4["scripts/04-classify.sh<br/>fans out classify-one.sh per repo via gh api"]
    s4 --> ndjson["classified.ndjson"]
    ndjson --> s5["scripts/05-aggregate.sh"]
    s5 --> out["data/projects.json<br/>data/projects.csv<br/>data/summary.md"]
```

Intermediates (`raw/`, `candidates.json`, `classified.*`) are gitignored; only
`data/`, the input lists, and the scripts are tracked.

## Requirements

- `bash`
- [`gh`](https://cli.github.com/) — the GitHub CLI, **authenticated** (`gh auth status`)
- [`jq`](https://jqlang.github.io/jq/)

There is nothing to install or build: clone the repo and run the scripts in
place.

## Quickstart

```bash
gh auth status            # must be authenticated first
./update.sh               # full refresh (cutoff = 180 days ago, parallelism = 12)
less data/summary.md      # eyeball the distributions and top-N tables
```

## Usage

### Running the pipeline

`./update.sh` runs all five stages. Behaviour is controlled by environment
variables:

| Variable | Default | Effect |
|----------|---------|--------|
| `CUTOFF` | 180 days ago (`YYYY-MM-DD`) | Activity window — a repo must have been pushed on/after this date. |
| `PAR` | `12` | Classifier parallelism (`xargs -P`). Higher is faster but watch `gh api rate_limit`. |
| `SKIP_FETCH` | `0` | When `1`, skip the org-enum + topic-search stages and re-use the cached `raw/` dumps. |

```bash
CUTOFF=2025-09-01 ./update.sh   # longer / shorter activity window
PAR=20 ./update.sh              # more classifier parallelism
SKIP_FETCH=1 ./update.sh        # only re-classify + re-aggregate from cached raw/
```

The pipeline stages, in order:

1. [`scripts/01-enumerate-orgs.sh`](./scripts/01-enumerate-orgs.sh) → `raw/org_<owner>.json` for every line in `orgs.txt`
2. [`scripts/02-search-topics.sh`](./scripts/02-search-topics.sh) → `raw/topic_<topic>.json` for every line in `topics.txt`
3. [`scripts/03-merge-candidates.sh`](./scripts/03-merge-candidates.sh) → `candidates.json` (deduped, filtered)
4. [`scripts/04-classify.sh`](./scripts/04-classify.sh) → `classified.ndjson` (one JSON line per repo, via [`scripts/classify-one.sh`](./scripts/classify-one.sh))
5. [`scripts/05-aggregate.sh`](./scripts/05-aggregate.sh) → `data/projects.json`, `data/projects.csv`, `data/summary.md`

### Scope

A repo is **active** if it satisfies all of:

- pushed in the last 6 months (configurable via `CUTOFF`),
- not archived,
- not a fork (a small allowlist exists for known maintained forks).

A repo is a **Cardano project** if it lands in either discovery channel:

1. **Org enumeration** — listed in [`orgs.txt`](./orgs.txt). Catches the long tail of
   no-stars-yet-but-real work from known Cardano-aligned orgs.
2. **Topic search** — `topic:<x>` in [`topics.txt`](./topics.txt). Catches indie projects from orgs
   not on the list.

Both channels' results are unioned and deduped. A repo seen in both is tagged
`source: both`.

### Classification axes

For each repo, classification fields are derived via `gh api` calls against the default branch:

| Field | How it's detected |
|-------|--------------------|
| `language`, `stars`, `license`, `pushed_at` | GitHub REST metadata |
| `ci` | `github-actions` when `.github/workflows/` holds at least one workflow file; `+gitlab-ci` appended when a root `.gitlab-ci.yml` exists. (The classifier also probes for `.buildkite` / `.circleci`, but its root check matches files only, so those directory-based configs are not currently detected.) |
| `cd` | Workflow name fingerprint (`release-please`, `release`, `publish`, `deploy`, `docker`, `cachix`) or `release-please-config.json` |
| `onchain_stack` | `aiken.toml` (Aiken), `plutus.json` (CIP-57 blueprint), or first `*.cabal` mentioning `plutus-tx` / `plutus-ledger` (→ `plutus-tx`) or `scalus` (→ `scalus`) |
| `offchain_sdk` | README mentions of Mesh, Lucid/Evolution, PyCardano, cardano-client-lib, blaze, ouroboros-network, pallas-cardano, CSL, CML |
| `chain_access` | README mentions of Blockfrost, Ogmios, Kupo, Koios, Maestro, Carp, Dolos, Oura, Pallas, and `node-to-client` / `node-to-node` literals |
| `nix_flake`, `dockerfile` | `flake.nix` / `Dockerfile` at repo root |

The README-only fingerprint for `offchain_sdk` and `chain_access` is a **floor**, not a ceiling — a
repo that doesn't mention Blockfrost in its README but uses it in code will be missed. The exact
keyword lists live in [`scripts/classify-one.sh`](./scripts/classify-one.sh).

### Adding an org or topic

Edit [`orgs.txt`](./orgs.txt) or [`topics.txt`](./topics.txt) and re-run `./update.sh`.

### Sanity check

If you change the scope, run a calibration check against an org you know is active. For example,
`lambdasistemi` has many serious zero-star repos that any search relying on `stars >= 10` will
miss — if the active set ends up below ~40 lambdasistemi repos, the search is broken.

### Caveats

- The chain-access and SDK fingerprints look only at the README. Repos that don't mention their
  dependencies prominently will be under-counted.
- The `license` field has duplicate encodings (`mit` vs `MIT License`) because the GitHub repo-list
  and search endpoints return different shapes. Normalization is a TODO.
- The `onchain_stack` detection is shallow — it only inspects root-level files and the first
  `.cabal` file. Multi-package Haskell repos or nested Aiken projects may slip through.

## Documentation

- **Refresh playbook:** [`skills/cardano-survey-update/SKILL.md`](./skills/cardano-survey-update/SKILL.md) — the
  step-by-step procedure (a human or an agent) follows to regenerate the dataset.
- **Escrow recipe:** [`recipes/escrow.md`](./recipes/escrow.md) — curated, commit-pinned code pointers
  for building a 2-party time-locked escrow across Cardano stacks.
- **For AI agents, start at [AGENTS.md](AGENTS.md)** — it indexes the repo and the
  [`skills/`](./skills) directory (a repository-orientation guide and the refresh playbook).

## Development

There is no build step or test suite; the project is plain `bash` + `gh` + `jq`.

- Run individual stages directly, e.g. `bash scripts/03-merge-candidates.sh`
  (stages 02 and 03 expect `CUTOFF` in the environment).
- When iterating on classification logic rather than scope, use
  `SKIP_FETCH=1 ./update.sh` to avoid re-querying GitHub.
- Before committing a refresh, eyeball `data/summary.md` against the previous
  snapshot — a large diff with no scope change is almost always a fingerprint
  regression, not a real change. See the refresh playbook for the full checklist.

## License

[CC-BY-4.0](https://creativecommons.org/licenses/by/4.0/) for the data; code under
[Apache-2.0](./LICENSE).
