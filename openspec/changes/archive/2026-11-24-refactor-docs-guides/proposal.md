# Proposal

## Why

The docs are accurate but fragmented: installation is repeated in three places, examples are scattered and several public APIs (`RingServer`, `Cluster`, telemetry, persistence) have only terse snippets without runnable verification. As the library grows, stale or unverified examples are a liability. A focused docs overhaul with executable examples makes the public API discoverable and keeps examples correct.

## What Changes

- **Restructure README** into a concise landing page: features, install, one end-to-end example, guide index — remove duplicated tutorial content.
- **Refactor `guides/getting_started.md`** into a linear tutorial with progressive, copy-pasteable examples (nodes → ring → lookup → replication → membership → errors).
- **Refactor `guides/configuration.md`** with a single canonical options table, worked examples for weights/phantoms/algorithms, and a telemetry + persistence example.
- **Refactor `guides/implementation_strategies.md`** with a decision table and a verified parity snippet.
- **Add `guides/persistence.md`** covering codec, file store, ETS store, and `RingServer` persistence options, with examples.
- **Add runnable doctests** to public module `@doc` blocks (`ExRingRing`, `ExRingRing.Persistence*`, `RingServer`) so examples are verified by `mix test`.
- **Add a guide example verification test** that extracts and compiles/evaluates the fenced `elixir` code blocks from the guides where safe, or otherwise asserts key snippets stay in sync with the API.
- **Cross-link guides** from README and each other; add a docs index and consistent headings.

**BREAKING**: none — documentation and doctests only; no runtime behavior changes.

## Capabilities

### New Capabilities
- (none — documentation-only change; `skip_specs: true` is set)

### Modified Capabilities
- (none — no requirement-level behavior change)

## Impact

- Affected files: `README.md`, `guides/*.md`, module `@doc` blocks in `lib/ex_ring_ring*.ex`, new test under `test/`.
- APIs: no API signature changes; public API examples become executable doctests.
- Dependencies: none.
- Systems: docs build and `mix test` doctests; no runtime impact.