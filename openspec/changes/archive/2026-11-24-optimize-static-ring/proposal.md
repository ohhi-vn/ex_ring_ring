# Proposal

## Why

The scaling benchmark only measured `ring.add_node`: static goes from 283 µs (1 node) to 876 µs (5 nodes), while dynamic stays ~155–200 µs. Two problems: the benchmark never exercises reads (where static should win), and static's `add_nodes/2` rebuilds every virtual node — re-hashing all existing nodes instead of only the changed ones. An ad-hoc read check shows static `collect_nodes(3)` is ~1.8x faster than dynamic, but this is not captured in the suite.

## What Changes

- **Cache virtual nodes per node** in static state (`vnodes_by_key`) so `add_nodes/2` only computes virtual nodes for added/replaced nodes; unchanged nodes are reused from the cache.
- **Keep `remove_nodes/2` cheap** by pruning the cache and filtering the sorted tuple as today.
- **Add read benchmarks** for `find_node/2` and `collect_nodes/3` across static/dynamic at 1–5 nodes, so static's read advantage is measured and guarded.
- **Document measured trade-offs** in `guides/implementation_strategies.md` with updated complexity and benchmark notes.
- Add regression tests proving cached state produces results identical to a freshly built ring after add/remove churn.

**BREAKING**: none — internal state layout changes only; public ring behavior is unchanged.

## Capabilities

### New Capabilities
- (none — performance/tooling change; `skip_specs: true` is set)

### Modified Capabilities
- (none — no requirement-level behavior change)

## Impact

- Affected code: `lib/ex_ring_ring/infrastructure/hash_ring/static.ex`, `bench/scale.exs`, `guides/implementation_strategies.md`, tests under `test/`.
- APIs: unchanged.
- Dependencies: none.
- Systems: benchmark results and documentation; no runtime semantics change.