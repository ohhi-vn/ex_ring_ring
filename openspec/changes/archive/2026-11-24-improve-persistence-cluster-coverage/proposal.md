# Proposal

## Why

`mix test --cover` reports weak coverage for recently added code: `ExRingRing.Persistence` 25%, `.Ets` 73%, `.Codec` 81%, `.EtsStore` 83%, `.File` 87.5%, and `ExRingRing.Cluster` 88.6%. Uncovered paths include facade delegates, error envelopes, ETS edge cases, file-write failures, and cluster callback/PG fallbacks. Raising coverage guards these paths against regressions.

## What Changes

- **Facade test**: exercise every `ExRingRing.Persistence` delegate (`decode`, `save`, `save!`, `load`, `load!`, `ets_store`) — currently only `encode`/`decode!` are used.
- **Codec tests**: cover unsupported version, invalid format, and non-binary input error branches.
- **ETS tests**: cover `put_ring(table, nil)`, missing row (`not_found`), and store-init failure when a table name is already taken.
- **EtsStore tests**: cover reads via server pid, `get_nodes`, bulk `add_nodes`/`remove_nodes`, named/explicit table options, and duplicate-table init failure.
- **File tests**: cover corrupt-file load error, invalid parent path (`mkdir_failed`), and rename failure when the target is a directory.
- **Cluster tests**: cover zero-arg `start_link/0`, raising `on_join` callback, and PG broadcast to a second cluster member.
- Document any remaining defensive-only branches (PG start fallbacks, rescue handlers) that are impractical to trigger deterministically.

**BREAKING**: none — test-only change.

## Capabilities

### New Capabilities
- (none — test-only change; `skip_specs: true` is set)

### Modified Capabilities
- (none — no runtime behavior changes)

## Impact

- Affected files: new/updated tests under `test/unit/` for persistence and cluster; no `lib/` changes expected.
- APIs: unchanged.
- Dependencies: none.
- Systems: `mix test --cover` results; project summary threshold is 85%.