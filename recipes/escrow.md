# Recipe: generic 2-party time-locked escrow

A starter pack of code pointers — URLs into production or canonical reference
code — for implementing a generic 2-party time-locked escrow on Cardano.
Each pointer addresses one of the **critical concerns** of escrow rather
than dumping a whole file, so a reader can follow the path of how each
problem is solved in each stack.

## Target shape

The escrow shape is deliberately the simplest non-trivial form:

- **Roles:** `buyer`, `seller`. No arbiter / third party.
- **Datum** (locked at the script): `{ buyer_pkh, seller_pkh, amount, deadline }`
- **Redeemer:** `Claim | Refund`
- **Spending logic:**
  - `Claim` — must be signed by the seller, **and** the tx must include the
    buyer's signature (cosigned release). Tx validity range must end **before
    or at** the deadline.
  - `Refund` — must be signed by the buyer. Tx validity range must start
    **strictly after** the deadline.

This deliberately omits arbiter / dispute paths, partial release, oracle
attestation, token escrow (vs ADA), and multi-tier deadlines. Each of those
is a separate recipe.

## How to read this

Each pointer cites:

- **url** — line-anchored permalink (pinned to a commit SHA) to a real file
- **concern** — which escrow concern this snippet illustrates
- **why** — one sentence on what the snippet teaches in context

A pointer is "production" if it lives in a maintained product repo (Hydra,
MeshJS contracts, bloxbean integration tests, lambdasistemi MPFS) or is the
canonical reference example shipped by the SDK / language project itself.

URLs were verified with `curl` at recipe time. If a permalink rots, search
the repo at the named path — the file usually moves, not disappears.

---

## On-chain

### Aiken

Aiken is the most active on-chain language in 2026; the survey shows 23
Aiken-tagged repos and most new dApps choose it. The pointers below give you
a complete validator path even though no single repo combines all four
concerns into one canonical escrow file.

| concern | url |
|---------|-----|
| datum + redeemer schema | [blockchain-unica/rosetta-smart-contracts/contracts/escrow/cardano/aiken/escrow.ak#L22-L33](https://github.com/blockchain-unica/rosetta-smart-contracts/blob/20987071661334e762d9d03cc86083b86bf5bed0/contracts/escrow/cardano/aiken/escrow.ak#L22-L33) |
| two-path spending logic | [blockchain-unica/rosetta-smart-contracts/contracts/escrow/cardano/aiken/escrow.ak#L63-L88](https://github.com/blockchain-unica/rosetta-smart-contracts/blob/20987071661334e762d9d03cc86083b86bf5bed0/contracts/escrow/cardano/aiken/escrow.ak#L63-L88) |
| deadline / validity range | [blockchain-unica/rosetta-smart-contracts/contracts/htlc/cardano/aiken/htlc.ak#L42-L62](https://github.com/blockchain-unica/rosetta-smart-contracts/blob/20987071661334e762d9d03cc86083b86bf5bed0/contracts/htlc/cardano/aiken/htlc.ak#L42-L62) |
| reusable validity-range helpers | [Anastasia-Labs/aiken-design-patterns/lib/aiken-design-patterns/validity-range-normalization.ak#L1-L40](https://github.com/Anastasia-Labs/aiken-design-patterns/blob/82bdbdfc727388d048f12c0a069d197bf9ffb477/lib/aiken-design-patterns/validity-range-normalization.ak#L1-L40) |
| state-machine datum (Active/Complete/Cancel + nonce) | [Jimmyh-world/Aiken-ref-guide/examples/escrow-contract/lib/escrow/helpers.ak#L1-L40](https://github.com/Jimmyh-world/Aiken-ref-guide/blob/5996ebb1b72a13845ac266a384b1e2caa954e06f/examples/escrow-contract/lib/escrow/helpers.ak#L1-L40) |
| multi-asset escrow validator (3 redeemer paths) | [MeshJS/mesh/packages/mesh-contract/src/escrow/unbound-value/validators/escrow.ak#L12-L26](https://github.com/MeshJS/mesh/blob/6d98c471f706ac0305e5aeb5060c6475db7125cf/packages/mesh-contract/src/escrow/unbound-value/validators/escrow.ak#L12-L26) |

**Gap to be aware of:** no single Aiken repo combines deadline +
two-signature paths in one annotated validator. The blockchain-unica
escrow gives you the path shape; the HTLC file from the same repo gives you
the validity-range pattern; you compose them yourself.

### PlutusTx (Haskell on-chain)

PlutusTx remains the reference eDSL for the ledger semantics (`Interval`,
`txSignedBy`, `POSIXTime`), but new shipped contracts have largely migrated
to Aiken. Use these pointers when you need to read the ledger-api source or
follow IOG's pioneer-program lectures.

| concern | url |
|---------|-----|
| canonical IOG vesting validator (datum + deadline + signature) | [input-output-hk/plutus-pioneer-program/code/Week03/lecture/Vesting.hs#L26-L52](https://github.com/input-output-hk/plutus-pioneer-program/blob/c459fa9830e9008423038713851a5e0f2f88a1b4/code/Week03/lecture/Vesting.hs#L26-L52) |
| multi-path validator pattern (`Redeem` / `Liquidate`) | [input-output-hk/plutus-pioneer-program/code/Week09/lecture/on-chain/Collateral.hs#L58-L76](https://github.com/input-output-hk/plutus-pioneer-program/blob/c459fa9830e9008423038713851a5e0f2f88a1b4/code/Week09/lecture/on-chain/Collateral.hs#L58-L76) |
| `from` / `to` interval constructors (deadline encoding) | [IntersectMBO/plutus/plutus-ledger-api/src/PlutusLedgerApi/V1/Data/Interval.hs#L463-L471](https://github.com/IntersectMBO/plutus/blob/772a9f3f517ab6523645fa1539f94f7e22caa4ca/plutus-ledger-api/src/PlutusLedgerApi/V1/Data/Interval.hs#L463-L471) |
| `txSignedBy` implementation (signature predicate) | [IntersectMBO/plutus/plutus-ledger-api/src/PlutusLedgerApi/V2/Contexts.hs#L223-L227](https://github.com/IntersectMBO/plutus/blob/772a9f3f517ab6523645fa1539f94f7e22caa4ca/plutus-ledger-api/src/PlutusLedgerApi/V2/Contexts.hs#L223-L227) |
| production-grade vesting validator (partial unlock + `lowerInclusiveTime`) | [IntersectMBO/plutus/plutus-benchmark/linear-vesting/src/LinearVesting/Validator.hs#L211-L283](https://github.com/IntersectMBO/plutus/blob/772a9f3f517ab6523645fa1539f94f7e22caa4ca/plutus-benchmark/linear-vesting/src/LinearVesting/Validator.hs#L211-L283) |
| advanced state-machine reference (Hydra Head) | [cardano-scaling/hydra/hydra-plutus/src/Hydra/Contract/Head.hs#L75-L94](https://github.com/cardano-scaling/hydra/blob/f77e17fb48befca18b80cb3e7b2035a9d6762fcd/hydra-plutus/src/Hydra/Contract/Head.hs#L75-L94) |

**Notable absence:** the bidirectional buyer↔seller escrow pattern is not
present in canonical IOG repos — the pioneer-program covers vesting and
auction; production Haskell escrow now lives mostly in MLabs / commercial
codebases.

### Scalus (Scala 3 — on-chain *and* off-chain)

Scalus is unusual because it can ship the **on-chain validator** and the
**off-chain tx builder** from one Scala 3 codebase, compiled to Plutus V3
on-chain and to JVM bytecode (or via Scala.js to the browser) off-chain.
The `scalus3/scalus` repo contains an explicit escrow reference (validator +
off-chain + emulator-based tests) — the only stack in this recipe that
ships a complete bidirectional escrow example end-to-end.

| concern | side | url |
|---------|------|-----|
| datum + redeemer (`Config` case class + `Action` enum, `derives FromData, ToData`) | onchain | [scalus3/scalus/scalus-examples/.../EscrowValidator.scala#L20-L33](https://github.com/scalus3/scalus/blob/4a8ba40bd0acb5f98b26b6e677387e8e3ea094f7/scalus-examples/jvm/src/main/scala/scalus/examples/escrow/EscrowValidator.scala#L20-L33) |
| three-branch validator (Deposit / Pay / Refund) | onchain | [scalus3/scalus/scalus-examples/.../EscrowValidator.scala#L48-L75](https://github.com/scalus3/scalus/blob/4a8ba40bd0acb5f98b26b6e677387e8e3ea094f7/scalus-examples/jvm/src/main/scala/scalus/examples/escrow/EscrowValidator.scala#L48-L75) |
| `tx.isSignedBy(pkh)` + own-input/output lookup by credential | onchain | [scalus3/scalus/scalus-examples/.../EscrowValidator.scala#L110-L125](https://github.com/scalus3/scalus/blob/4a8ba40bd0acb5f98b26b6e677387e8e3ea094f7/scalus-examples/jvm/src/main/scala/scalus/examples/escrow/EscrowValidator.scala#L110-L125) |
| `txInfo.getValidityStartTime` POSIXTime interval handling (vesting reference) | onchain | [scalus3/scalus/scalus-examples/.../VestingValidator.scala#L68-L75](https://github.com/scalus3/scalus/blob/4a8ba40bd0acb5f98b26b6e677387e8e3ea094f7/scalus-examples/jvm/src/main/scala/scalus/examples/vesting/VestingValidator.scala#L68-L75) |
| lock tx: `Tx().from(...).payToContract(addr, Amount.ada(...), toPlutusData(datum))` | offchain | [scalus3/scalus/scalus-examples/.../EscrowOffchain.scala#L76-L89](https://github.com/scalus3/scalus/blob/4a8ba40bd0acb5f98b26b6e677387e8e3ea094f7/scalus-examples/jvm/src/main/scala/scalus/examples/escrow/EscrowOffchain.scala#L76-L89) |
| spend: `ScriptTx().collectFrom(utxo, redeemer).attachSpendingValidator(script).withRequiredSigners(...)` | offchain | [scalus3/scalus/scalus-examples/.../EscrowOffchain.scala#L203-L228](https://github.com/scalus3/scalus/blob/4a8ba40bd0acb5f98b26b6e677387e8e3ea094f7/scalus-examples/jvm/src/main/scala/scalus/examples/escrow/EscrowOffchain.scala#L203-L228) |
| compile to UPLC: `compileWithOptions(...).toUplc(true).plutusV3.doubleCborHex` | both | [scalus3/scalus/scalus-examples/.../EscrowOffchain.scala#L45-L50](https://github.com/scalus3/scalus/blob/4a8ba40bd0acb5f98b26b6e677387e8e3ea094f7/scalus-examples/jvm/src/main/scala/scalus/examples/escrow/EscrowOffchain.scala#L45-L50) |
| emulator-based test (deposit → pay flow, `ExUnits` cost assertions) | onchain | [scalus3/scalus/scalus-examples/.../EscrowTest.scala#L17-L60](https://github.com/scalus3/scalus/blob/4a8ba40bd0acb5f98b26b6e677387e8e3ea094f7/scalus-examples/jvm/src/test/scala/scalus/examples/escrow/EscrowTest.scala#L17-L60) |

**State of Scalus in 2026:** Production-ready and uniquely full-stack — same
codebase yields the validator (Plutus V1/V2/V3), the JVM/JS off-chain
builder, and an in-process emulator for tests. The off-chain layer rests on
bloxbean's cardano-client-lib (so the tx-builder ergonomics inherit from
there). Ecosystem is much smaller than Aiken or PlutusTx — production
shipping is niche; the sweet spot is teams with Scala expertise that want
one codebase across validator + backend + frontend.

### OpShin (Python compiles to UPLC)

OpShin is actively developed but production deployments are rare; the
ecosystem is mostly proof-of-concept and education. The strongest pointer is
the nicolasphilipp escrow, which is a complete two-party escrow with
buyer-signature and product-hash checks.

| concern | url |
|---------|-----|
| full escrow datum + Union redeemer | [nicolasphilipp/smart-escrow/cardano/opshin/escrow/escrow.py#L7-L28](https://github.com/nicolasphilipp/smart-escrow/blob/98d0cb29a81cc1168054342999a4e3e8d85519e6/cardano/opshin/escrow/escrow.py#L7-L28) |
| full two-path validator logic | [nicolasphilipp/smart-escrow/cardano/opshin/escrow/escrow.py#L53-L89](https://github.com/nicolasphilipp/smart-escrow/blob/98d0cb29a81cc1168054342999a4e3e8d85519e6/cardano/opshin/escrow/escrow.py#L53-L89) |
| canonical vesting params (dataclass) | [OpShin/opshin/examples/smart_contracts/vesting.py#L5-L9](https://github.com/OpShin/opshin/blob/e94c181daf81333ffb421798b70440b99a09201c/examples/smart_contracts/vesting.py#L5-L9) |
| deadline check via `is_after` / `deadline_reached` | [OpShin/opshin/examples/smart_contracts/vesting.py#L15-L28](https://github.com/OpShin/opshin/blob/e94c181daf81333ffb421798b70440b99a09201c/examples/smart_contracts/vesting.py#L15-L28) |
| canonical signature check idiom | [OpShin/opshin/examples/smart_contracts/vesting.py#L11-L13](https://github.com/OpShin/opshin/blob/e94c181daf81333ffb421798b70440b99a09201c/examples/smart_contracts/vesting.py#L11-L13) |
| `Union` redeemer with explicit `CONSTR_ID` | [OpShin/opshin-pioneer-program/src/week02/lecture/custom_types.py#L4-L10](https://github.com/OpShin/opshin-pioneer-program/blob/72026794bb28015141ec0220c83d7f683419a7da/src/week02/lecture/custom_types.py#L4-L10) |

---

## Off-chain

### TypeScript (Mesh / Evolution / Blaze)

The TypeScript SDKs sit at different abstraction levels: **Mesh** ships
ready-made contract classes; **Evolution** (the maintained Lucid fork)
gives you mid-level `pay.ToContract` / `collectFrom`; **Blaze** is the
lowest-level, closest to raw CBOR. The MeshJS repo even ships an `escrow`
contract folder you can read end-to-end.

| concern | sdk | url |
|---------|-----|-----|
| ConStr0/ConStr1 datum + redeemer helpers | mesh | [MeshJS/mesh/packages/mesh-contract/src/escrow/offchain.ts#L30-L65](https://github.com/MeshJS/mesh/blob/6d98c471f706ac0305e5aeb5060c6475db7125cf/packages/mesh-contract/src/escrow/offchain.ts#L30-L65) |
| lock tx: pay to script + `txOutInlineDatumValue` | mesh | [MeshJS/mesh/packages/mesh-contract/src/escrow/offchain.ts#L87-L100](https://github.com/MeshJS/mesh/blob/6d98c471f706ac0305e5aeb5060c6475db7125cf/packages/mesh-contract/src/escrow/offchain.ts#L87-L100) |
| spend with cosigned redeemer (`requiredSignerHash` × 2) | mesh | [MeshJS/mesh/packages/mesh-contract/src/escrow/offchain.ts#L208-L257](https://github.com/MeshJS/mesh/blob/6d98c471f706ac0305e5aeb5060c6475db7125cf/packages/mesh-contract/src/escrow/offchain.ts#L208-L257) |
| `unixTimeToEnclosingSlot` + `.invalidBefore` | mesh | [MeshJS/mesh/packages/mesh-contract/src/vesting/offchain.ts#L70-L113](https://github.com/MeshJS/mesh/blob/6d98c471f706ac0305e5aeb5060c6475db7125cf/packages/mesh-contract/src/vesting/offchain.ts#L70-L113) |
| inline-vs-hash datum encoding (`Data.to`) | evolution | [Anastasia-Labs/lucid-evolution/packages/lucid/test/specs/datums.ts#L16-L28](https://github.com/Anastasia-Labs/lucid-evolution/blob/d93b3d9799120e05001e948b31cd5b15a5bf0a3d/packages/lucid/test/specs/datums.ts#L16-L28) |
| `collectFrom(utxos, redeemer)` | evolution | [Anastasia-Labs/lucid-evolution/packages/lucid/src/tx-builder/TxBuilder.ts#L64-L68](https://github.com/Anastasia-Labs/lucid-evolution/blob/d93b3d9799120e05001e948b31cd5b15a5bf0a3d/packages/lucid/src/tx-builder/TxBuilder.ts#L64-L68) |
| `validFrom` / `validTo` | evolution | [Anastasia-Labs/lucid-evolution/packages/lucid/src/tx-builder/TxBuilder.ts#L169-L170](https://github.com/Anastasia-Labs/lucid-evolution/blob/d93b3d9799120e05001e948b31cd5b15a5bf0a3d/packages/lucid/src/tx-builder/TxBuilder.ts#L169-L170) |
| end-to-end lock + spend with Kupmios | blaze | [butaneprotocol/blaze-cardano/examples/kupmios/evaluate.ts#L46-L80](https://github.com/butaneprotocol/blaze-cardano/blob/9a9d47798350f5c858dce789a8de6bb4bd7c25e1/examples/kupmios/evaluate.ts#L46-L80) |
| `addInput(utxo, redeemer)` low-level | blaze | [butaneprotocol/blaze-cardano/packages/blaze-tx/src/TxBuilder.ts#L433-L485](https://github.com/butaneprotocol/blaze-cardano/blob/9a9d47798350f5c858dce789a8de6bb4bd7c25e1/packages/blaze-tx/src/TxBuilder.ts#L433-L485) |
| production template: lock + mint + unlock end-to-end | mesh | [MeshJS/mesh-aiken-template/mesh/transactions/tx.ts#L1-L166](https://github.com/MeshJS/mesh-aiken-template/blob/4e052ea0756b22717b6e3098fbc769e639526d90/mesh/transactions/tx.ts#L1-L166) |

### PyCardano (Python off-chain)

PyCardano's main strength is dataclass-based `PlutusData` serialization —
you write the escrow datum as a `@dataclass` and CBOR encoding is automatic.
The canonical reference is `examples/plutus/forty_two/`.

| concern | url |
|---------|-----|
| `PlutusData` base class (datum/redeemer base) | [Python-Cardano/pycardano/pycardano/plutus.py#L519-L570](https://github.com/Python-Cardano/pycardano/blob/46382fdd10341942cdf4797224cd733025be9348/pycardano/plutus.py#L519-L570) |
| lock tx: `TransactionOutput(script_address, lovelace, datum=...)` | [Python-Cardano/pycardano/examples/plutus/forty_two/forty_two.py#L72-L84](https://github.com/Python-Cardano/pycardano/blob/46382fdd10341942cdf4797224cd733025be9348/examples/plutus/forty_two/forty_two.py#L72-L84) |
| spend tx: `add_script_input` + `Redeemer` + `build_and_sign` | [Python-Cardano/pycardano/examples/plutus/forty_two/forty_two.py#L86-L119](https://github.com/Python-Cardano/pycardano/blob/46382fdd10341942cdf4797224cd733025be9348/examples/plutus/forty_two/forty_two.py#L86-L119) |
| `validity_start` + `ttl` override (for `Refund` after deadline) | [Python-Cardano/pycardano/test/pycardano/test_txbuilder.py#L2621-L2660](https://github.com/Python-Cardano/pycardano/blob/46382fdd10341942cdf4797224cd733025be9348/test/pycardano/test_txbuilder.py#L2621-L2660) |
| `required_signers` + multi-skey signing | [Python-Cardano/pycardano/pycardano/txbuilder.py#L130-L145](https://github.com/Python-Cardano/pycardano/blob/46382fdd10341942cdf4797224cd733025be9348/pycardano/txbuilder.py#L130-L145) |
| chain query: `BlockFrostChainContext.utxos(script_address)` | [Python-Cardano/pycardano/examples/plutus/forty_two/forty_two.py#L28-L32](https://github.com/Python-Cardano/pycardano/blob/46382fdd10341942cdf4797224cd733025be9348/examples/plutus/forty_two/forty_two.py#L28-L32) |
| full lock→spend integration test | [Python-Cardano/pycardano/integration-test/test/test_plutus.py#L115-L180](https://github.com/Python-Cardano/pycardano/blob/46382fdd10341942cdf4797224cd733025be9348/integration-test/test/test_plutus.py#L115-L180) |

### Java (bloxbean/cardano-client-lib)

bloxbean's library has a fluent `QuickTxBuilder` + a lower-level `ScriptTx`
API. Integration tests are the best teaching material — they exercise full
spending flows including collateral, fees, and datum hashes.

| concern | url |
|---------|-----|
| `Output` builder (datum + inline flag + script ref) | [bloxbean/cardano-client-lib/function/src/main/java/com/bloxbean/cardano/client/function/Output.java#L47-L63](https://github.com/bloxbean/cardano-client-lib/blob/cc408c92f4fb789c450cd6d4b8ef47350a854a8c/function/src/main/java/com/bloxbean/cardano/client/function/Output.java#L47-L63) |
| lock tx: `.payToContract(scriptAddress, amount, plutusData)` | [bloxbean/cardano-client-lib/quicktx/src/it/.../ScriptTxIT.java#L175-L189](https://github.com/bloxbean/cardano-client-lib/blob/cc408c92f4fb789c450cd6d4b8ef47350a854a8c/quicktx/src/it/java/com/bloxbean/cardano/client/quicktx/ScriptTxIT.java#L175-L189) |
| spend tx: `collectFrom` + `attachSpendingValidator` + `withRequiredSigners` | [bloxbean/cardano-client-lib/quicktx/src/it/.../ScriptTxIT.java#L74-L89](https://github.com/bloxbean/cardano-client-lib/blob/cc408c92f4fb789c450cd6d4b8ef47350a854a8c/quicktx/src/it/java/com/bloxbean/cardano/client/quicktx/ScriptTxIT.java#L74-L89) |
| `setValidityStartInterval` (native script time-lock — pattern reuses for Plutus) | [bloxbean/cardano-client-examples/.../TimeLockScriptWithRegularAddress.java#L124-L126](https://github.com/bloxbean/cardano-client-examples/blob/d485b98944550c0e58c63a7f144048b8691ed1c1/src/test/java/com/bloxbean/cardano/client/example/timelock/TimeLockScriptWithRegularAddress.java#L124-L126) |
| chain query: `UtxoSelectionStrategy` against script address | [bloxbean/cardano-client-lib/integration-test/.../ContractTransactionIT.java#L119-L123](https://github.com/bloxbean/cardano-client-lib/blob/cc408c92f4fb789c450cd6d4b8ef47350a854a8c/integration-test/src/it/java/com/bloxbean/cardano/client/backend/api/helper/ContractTransactionIT.java#L119-L123) |
| `@Constr(alternative = N)` for typed datum modelling | [bloxbean/cardano-client-lib/annotation-processor/src/test/resources/TestData.java#L10-L18](https://github.com/bloxbean/cardano-client-lib/blob/cc408c92f4fb789c450cd6d4b8ef47350a854a8c/annotation-processor/src/test/resources/TestData.java#L10-L18) |

### Rust (Pallas)

Rust's Cardano off-chain is primitive-level, not a batteries-included dApp
SDK. The dominant crate family is **txpipe/pallas**: `pallas-primitives`
(types), `pallas-codec` (CBOR/FLAT), `pallas-txbuilder` (fluent builder),
`pallas-crypto` (Ed25519 + Blake2b), `pallas-network` (N2C/N2N
miniprotocols). For chain queries without a local node socket, the
production options are `blockfrost-rust` and `maestro-cardano-rust-sdk`.
You hand-orchestrate script hashing, datum encoding, redeemer layout,
witness assembly, and collateral; there is **no `lucid.sendTx(tx)`
equivalent** in Rust.

| concern | crate | url |
|---------|-------|-----|
| `PlutusData` enum with CBOR encode/decode | pallas-primitives | [txpipe/pallas/pallas-primitives/src/plutus_data.rs#L14-L30](https://github.com/txpipe/pallas/blob/e2022d4/pallas-primitives/src/plutus_data.rs#L14-L30) |
| lock tx: `Output::set_inline_datum` (CIP-32) | pallas-txbuilder | [txpipe/pallas/pallas-txbuilder/src/transaction/model.rs#L553-L565](https://github.com/txpipe/pallas/blob/e2022d4/pallas-txbuilder/src/transaction/model.rs#L553-L565) |
| spend tx: `StagingTransaction::add_spend_redeemer` | pallas-txbuilder | [txpipe/pallas/pallas-txbuilder/src/transaction/model.rs#L370-L387](https://github.com/txpipe/pallas/blob/e2022d4/pallas-txbuilder/src/transaction/model.rs#L370-L387) |
| script + datum + redeemer attachment | pallas-txbuilder | [txpipe/pallas/pallas-txbuilder/src/transaction/model.rs#L278-L302](https://github.com/txpipe/pallas/blob/e2022d4/pallas-txbuilder/src/transaction/model.rs#L278-L302) |
| `valid_from_slot` / `valid_until_slot` | pallas-txbuilder | [txpipe/pallas/pallas-txbuilder/src/transaction/model.rs#L204-L217](https://github.com/txpipe/pallas/blob/e2022d4/pallas-txbuilder/src/transaction/model.rs#L204-L217) |
| N2C `GetUTxOByAddress` / `GetUTxOByTxIn` query | pallas-network | [txpipe/pallas/pallas-network/src/miniprotocols/localstate/queries_v16/mod.rs#L47-L78](https://github.com/txpipe/pallas/blob/e2022d4/pallas-network/src/miniprotocols/localstate/queries_v16/mod.rs#L47-L78) |
| `BuiltTransaction::sign` (Ed25519 witness) | pallas-txbuilder + pallas-crypto | [txpipe/pallas/pallas-txbuilder/src/transaction/model.rs#L790-L810](https://github.com/txpipe/pallas/blob/e2022d4/pallas-txbuilder/src/transaction/model.rs#L790-L810) |

**State of Rust off-chain in 2026:** Pallas is mature and ships in
production for infrastructure (Oura, Dolos, Scrolls, parts of SundaeSwap's
sync stack). Application-layer dApps (escrow, swap, auction) are not
shipping purely in Rust — teams that try compose `pallas-txbuilder` +
`blockfrost-rust`/`maestro-sdk` themselves, accepting the lower ergonomics
in exchange for control. Naumachia (nau-labs) attempted the dApp-framework
layer but hasn't reached critical mass.

### Haskell off-chain (cardano-api)

`plutus-apps` / `Plutus.Contract` is **retired**. The 2026 pattern is to
build `TxBodyContent BuildTx` directly with `cardano-api`. Hydra is the
benchmark production codebase; `lambdasistemi/cardano-mpfs-offchain` is a
smaller-scope but readable production example of script-witnessed tx
building.

| concern | url |
|---------|-----|
| lock-tx-style `TxBodyContent` with inline datum on output | [cardano-scaling/hydra/hydra-tx/src/Hydra/Tx/Close.hs#L66-L74](https://github.com/cardano-scaling/hydra/blob/f77e17fb48befca18b80cb3e7b2035a9d6762fcd/hydra-tx/src/Hydra/Tx/Close.hs#L66-L74) |
| spend with `mkScriptWitness` + `InlineScriptDatum` + redeemer | [cardano-scaling/hydra/hydra-tx/src/Hydra/Tx/Close.hs#L82-L90](https://github.com/cardano-scaling/hydra/blob/f77e17fb48befca18b80cb3e7b2035a9d6762fcd/hydra-tx/src/Hydra/Tx/Close.hs#L82-L90) |
| `TxValidityLowerBound` + `TxValidityUpperBound` set together | [cardano-scaling/hydra/hydra-tx/src/Hydra/Tx/Close.hs#L72-L73](https://github.com/cardano-scaling/hydra/blob/f77e17fb48befca18b80cb3e7b2035a9d6762fcd/hydra-tx/src/Hydra/Tx/Close.hs#L72-L73) |
| complex two-script-input spend with output datum rewrite | [cardano-scaling/hydra/hydra-tx/src/Hydra/Tx/Increment.hs#L77-L106](https://github.com/cardano-scaling/hydra/blob/f77e17fb48befca18b80cb3e7b2035a9d6762fcd/hydra-tx/src/Hydra/Tx/Increment.hs#L77-L106) |
| canonical `TxValidity{Lower,Upper}Bound` types | [IntersectMBO/cardano-api/cardano-api/src/Cardano/Api/Tx.hs#L291-L292](https://github.com/IntersectMBO/cardano-api/blob/074ddaaa1d3d90da268829da5733bbd18388abe2/cardano-api/src/Cardano/Api/Tx.hs#L291-L292) |
| real production `Data` encoding for an escrow-shaped MPFS datum | [lambdasistemi/cardano-mpfs-offchain/.../Boot/Transaction.hs#L63-L80](https://github.com/lambdasistemi/cardano-mpfs-offchain/blob/a3e2db0de9416f34b1e6d60f81375973ce2850f7/cardano-mpfs-offchain/lib/Cardano/MPFS/TxBuilder/Real/Boot/Transaction.hs#L63-L80) |
| key witness construction & Conway-era signing | [lambdasistemi/cardano-wallet-sign/lib/Cardano/Wallet/Sign.hs#L79-L87](https://github.com/lambdasistemi/cardano-wallet-sign/blob/6f56315bd0b2a533ae1d9e306e96f21c30f4a479/lib/Cardano/Wallet/Sign.hs#L79-L87) |

---

## Notable gaps in the ecosystem

- **No canonical 2-party-with-deadline Aiken escrow.** Examples either show
  the path shape (`Deposit | Pay | Refund` triples) or the deadline pattern,
  but not both in one annotated validator. (Scalus, oddly, does — see the
  Scalus section.)
- **PlutusTx production escrow is rare.** New work has moved to Aiken;
  the IOG repos cover vesting and auction, not bidirectional escrow.
- **OpShin production deployments are scarce.** The strongest pointer is a
  non-org repo (`nicolasphilipp/smart-escrow`); no top-N DeFi protocol ships
  OpShin contracts.
- **Java cardano-client-lib has no explicit Plutus-script escrow example.**
  The Native-script time-lock example is the closest match; you compose the
  Plutus pieces from `ScriptTxIT.java` yourself.
- **No high-level builder DSL exists in Haskell to replace `plutus-apps`.**
  Hydra's `Hydra.Tx.*` modules are the de facto pattern: hand-assemble
  `TxBodyContent` with lens combinators.
- **Rust has no high-level off-chain dApp SDK.** Pallas gives you the
  primitives; you compose them yourself. Application-layer dApps in pure
  Rust are not yet shipping.

## Source freshness

URLs are pinned to commit SHAs as of the date of `data/projects.json`. If
a commit gets force-pushed (rare) or a repo is deleted (rarer), the
permalink rots — but the file path is stable within most repos. If you
encounter a 404, search the repo for the same file name; it almost always
exists at a newer SHA.

## How this recipe was assembled

Seven parallel research agents — one per stack — searched both the
[survey data](../data/projects.json) and GitHub at large for production /
canonical Cardano code matching the escrow target shape. Every URL was
verified with `curl -sIL` returning 200 before commit. To regenerate or
extend (e.g. with arbiter / 3-party escrow, token escrow, oracle escrow),
follow [SKILL.md](../SKILL.md) and adapt the per-stack agent prompts.
