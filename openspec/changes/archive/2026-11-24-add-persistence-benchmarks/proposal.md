# Proposal

## Why

The library exposes four persistence paths (codec, file store, ETS store, durable RingServer) and two ring strategies, but there are no reproducible performance scripts. Without them, regressions in serialization cost or write amplification across a growing ring go unnoticed. A small Benchee-based suite makes these trade-offs measurable.

## What Changes

- Add Benchee as a **dev-only** dependency and `mix bench` aliases.
- Add `bench/benchmarks.exs` entrypoint with a shared support module for temp directories, node/ring fixtures, and cleanup.
- Add a persistence suite covering all four paths:
  - codec `encode/1` and `decode/1`
  - file `save/3` and `load/2`
  - ETS `put_ring/2` and `get_ring/1`
  - `RingServer` mutations with `persist_path` (synchronous and `:persist_async`)
- Add a scaling suite that benchmarks updates as the ring grows from **1 to 5 nodes**, comparing static/dynamic strategies with and without persistence.
- Add `bench/README.md` documenting how to run, tune, and interpret the suites.
- Add a smoke/parse test so benchmark scripts stay syntactically valid.

**BREAKING**: none — tooling only; no runtime or public API change.

## Capabilities

### New Capabilities
- (none — benchmark/tooling-only change; `skip_specs: true` is set)

### Modified Capabilities
- (none — no requirement-level behavior change)

## Impact

- Affected files: `mix.exs` (deps + aliases), new `bench/*.exs`, new `bench/README.md`, new test under `test/`.
- APIs: unchanged.
- Dependencies: `{:benchee, "~> 1.3", only: :dev}` (dev only, not shipped).
- Systems: `mix bench`, `mix bench.persistence`, `mix bench.scale`; CI unaffected unless explicitly invoked.