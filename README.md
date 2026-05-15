# cardano-projects-survey

A snapshot of GitHub repositories actively building on Cardano, classified by language, CI/CD,
on-chain stack, off-chain SDK, chain-access method, and license.

The current snapshot lives in [`data/`](./data):

- [`data/projects.json`](./data/projects.json) — full classified set
- [`data/projects.csv`](./data/projects.csv) — flat table
- [`data/summary.md`](./data/summary.md) — distributions, top-by-stars, top-by-recency, cross-tabs

## Scope

A repo is **active** if it satisfies all of:

- pushed in the last 6 months (configurable via `CUTOFF`),
- not archived,
- not a fork (a small allowlist exists for known maintained forks).

A repo is a **Cardano project** if it lands in either discovery channel:

1. **Org enumeration** — listed in [`orgs.txt`](./orgs.txt). Catches the long tail of
   no-stars-yet-but-real work from known Cardano-aligned orgs.
2. **Topic search** — `topic:<x>` in [`topics.txt`](./topics.txt). Catches indie projects from orgs
   not on the list.

Both channels' results are unioned and deduped.

## Classification axes

For each repo, classification fields are derived via `gh api` calls against the default branch:

| Field | How it's detected |
|-------|--------------------|
| `language`, `stars`, `license`, `pushed_at` | GitHub REST metadata |
| `ci` | Presence of `.github/workflows/` (GitHub Actions), `.buildkite/`, `.circleci/`, `.gitlab-ci.yml` |
| `cd` | Workflow name fingerprint (`release-please`, `release`, `publish`, `deploy`, `docker`, `cachix`) or `release-please-config.json` |
| `onchain_stack` | `aiken.toml` (Aiken), `plutus.json` (CIP-57 blueprint), `*.cabal` mentioning `plutus-tx` / `scalus` |
| `offchain_sdk` | README mentions of Mesh, Lucid/Evolution, PyCardano, cardano-client-lib, blaze, ouroboros-network, CSL, CML |
| `chain_access` | README mentions of Blockfrost, Ogmios, Kupo, Koios, Maestro, Carp, Dolos, Oura, Pallas, and `node-to-client` / `node-to-node` literals |
| `nix_flake`, `dockerfile` | `flake.nix` / `Dockerfile` at repo root |

The README-only fingerprint for `offchain_sdk` and `chain_access` is a **floor**, not a ceiling — a
repo that doesn't mention Blockfrost in its README but uses it in code will be missed.

## Updating

See [`SKILL.md`](./SKILL.md) for the playbook a Claude Code agent (or a human) follows to refresh
the dataset. The short version:

```bash
# Default: cutoff = 180 days ago, parallelism = 12
./update.sh

# Custom window / parallelism
CUTOFF=2025-09-01 PAR=20 ./update.sh

# Reuse cached raw/ dumps, only re-classify and re-aggregate
SKIP_FETCH=1 ./update.sh
```

The pipeline is:

1. `scripts/01-enumerate-orgs.sh` → `raw/org_<owner>.json` for every line in `orgs.txt`
2. `scripts/02-search-topics.sh` → `raw/topic_<topic>.json` for every line in `topics.txt`
3. `scripts/03-merge-candidates.sh` → `candidates.json` (deduped, filtered)
4. `scripts/04-classify.sh` → `classified.ndjson` (one JSON line per repo)
5. `scripts/05-aggregate.sh` → `data/projects.json`, `data/projects.csv`, `data/summary.md`

Intermediates (`raw/`, `candidates.json`, `classified.*`) are gitignored.

## Adding an org or topic

Edit [`orgs.txt`](./orgs.txt) or [`topics.txt`](./topics.txt) and re-run `./update.sh`.

## Sanity check

If you change the scope, run a calibration check against an org you know is active. For example,
`lambdasistemi` has many serious zero-star repos that any search relying on `stars >= 10` will
miss — if the active set ends up below ~40 lambdasistemi repos, the search is broken.

## Caveats

- The chain-access and SDK fingerprints look only at the README. Repos that don't mention their
  dependencies prominently will be under-counted.
- The `license` field has duplicate encodings (`mit` vs `MIT License`) because the GitHub repo-list
  and search endpoints return different shapes. Normalization is a TODO.
- The `onchain_stack` detection is shallow — it only inspects root-level files and the first
  `.cabal` file. Multi-package Haskell repos or nested Aiken projects may slip through.

## License

[CC-BY-4.0](https://creativecommons.org/licenses/by/4.0/) for the data; code under
[Apache-2.0](./LICENSE).
