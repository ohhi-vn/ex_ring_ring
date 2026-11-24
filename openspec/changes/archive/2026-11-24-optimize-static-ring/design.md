# Design

## Context

See proposal.md - Why. Static currently stores only the final sorted vnode tuple. `add_nodes/2` calls `build_vnodes/1`, which re-hashes every virtual node of every physical node (MD5/SHA over `{seq, key}`), making updates O(total vnodes × hash cost). Dynamic inserts only the changed node's vnodes into `:gb_trees`, so it wins updates despite worse read locality.

A read check on a 5-node ring: static `find_node` ~1.29 µs vs dynamic ~1.34 µs; static `collect_nodes(3)` ~1.40 µs vs dynamic ~2.59 µs (noisy, but static is at least as good). The suite must include these numbers.

## Goals / Non-Goals

**Goals:**
- Make static updates incremental: work proportional to changed nodes plus one linear pass to rebuild the sorted tuple.
- Preserve exact lookup/parity behavior, including collision tie ordering.
- Measure static vs dynamic on both reads and writes across 1–5 nodes.

**Non-Goals:**
- Changing the public API, hash algorithms, or vnode hashing scheme.
- Making static a better write structure than dynamic in all cases; goal is to remove needless re-hashing.
- Adding new dependencies.

## Decisions

1. **Per-node vnode cache**: extend static state with `vnodes_by_key: %{node_key => [VirtualNode.t()]}`. Rationale: the cache holds the derived vnodes for each node, so unchanged nodes need not be re-hashed. Memory roughly doubles for vnode structs; acceptable for the default read-optimized implementation.

2. **`make/2`**: build the cache for all (key-sorted) nodes, then flatten `Map.values(vnodes_by_key)` and sort by `{hash, sequence}` as today. Rationale: identical vnodes and ordering to the current implementation, so parity tests remain valid.

3. **`add_nodes/2`**: reduce the base state, compute vnodes only for the added/replaced nodes from the new base, update the cache, then rebuild the tuple from cached lists. Rationale: avoids `V × hash` work; only `K` nodes are hashed. Re-adding a node with a different weight naturally replaces its cache entry.

4. **`remove_nodes/2`**: delete keys from the cache and keep the existing tuple filter. Rationale: filtering is already O(V) and avoids a full sort; cache deletion keeps later adds correct.

5. **Benchmarks**: add `find_node` and `collect_nodes(3)` scenarios to `bench/scale.exs` using the same 1–5 node static/dynamic inputs. Rationale: without reads the benchmark tells the wrong story about static.

6. **Verification**: parity/collision/churn suites must pass unchanged; add a focused test that a cached ring after add/remove behaves identically to a freshly built ring on sampled items. Re-run `mix bench.scale` and compare static add times.

## Risks / Trade-offs

- [State shape change] → tests that inspect `impl_state` only read `.base`, so no breakage expected; verify with full suite.
- [Extra memory] → cached vnode lists duplicate the tuple contents; document in the strategies guide.
- [Tie ordering] → cache values are iterated in `Map.values` order, same as today's `build_vnodes`; sorting by `{hash, sequence}` preserves existing behavior.
- [Cache/tuple divergence] → every mutation updates both in one function; parity tests cover churn sequences.

## Migration Plan

1. Add cache to static state and update make/add/remove.
2. Add regression tests; run parity suites.
3. Extend benchmarks and docs; run full verification.

## Open Questions

- None.