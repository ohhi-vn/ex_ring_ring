# Proposal

## Why

The current benchmark suites measure isolated operations on a handful of sample keys: `find_node(ring, "item_42")`, `add_node` on 1–5 node rings, and persistence round-trips. That misses two real-world concerns: mixed read/write load, and the latency of add/remove when persistence must sync. It also uses a tiny key pool, so cache/hash behavior is unrealistic.

## What Changes

- Add a **mixed workload suite** with 60% reads (`find_node`, `collect_nodes`) and 40% writes (`add_node`, `remove_node`) per measured operation.
- Add a **sync latency suite** that measures add/remove end-to-end for in-memory rings, synchronous file-backed `RingServer`, and asynchronous persistence, reporting the time until the update call returns.
- Use a pool of **at least 100,000 distinct item keys** for reads, selected deterministically per iteration.
- Keep the existing 1–5 node scaling inputs so static/dynamic behavior is still compared at each size.
- Add `mix bench.mixed` / `mix bench.sync` aliases and include both suites in the combined `mix bench` entrypoint.
- Update `bench/README.md` and `guides/implementation_strategies.md` with the new workload descriptions and how to interpret them.

**BREAKING**: none — benchmark tooling only.

## Capabilities

### New Capabilities
- (none — tooling-only change; `skip_specs: true` is set)

### Modified Capabilities
- (none — no runtime behavior change)

## Impact

- Affected files: `bench/support.exs`, new `bench/mixed.exs`, new `bench/sync.exs`, `bench/benchmarks.exs`, `bench/README.md`, `guides/implementation_strategies.md`, `mix.exs` aliases, `test/bench_scripts_test.exs`.
- APIs: unchanged.
- Dependencies: none.
- Systems: benchmark runtime and documentation; CI unaffected.