# Design

## Context

See proposal.md - Why. Benchmark results on a 100-node ring: `codec.encode` 32.39 ms / 281,818 bytes (compressed full ring), `codec.decode` 14.73 ms, `file.save` 34.44 ms. Serializing nodes + config produced a 9,807-byte payload in 0.015 ms; rebuilding a static ring from it takes ~17.8 ms. The round-trip drops from ~47 ms to ~18 ms with a ~29x smaller payload.

## Goals / Non-Goals

**Goals:**
- Make encode and file save dramatically faster without changing the public API.
- Read existing v1 files.
- Keep compression available as an explicit trade-off.
- Prove the improvement with benchmark scenarios.

**Non-Goals:**
- Changing ring implementations or hashing behavior.
- Supporting non-BEAM readers or JSON persistence.
- Rewriting v1 files on read.

## Decisions

1. **Envelope**: v2 is `{:ex_ring_ring, 2, impl_module, config, nodes}`. Rationale: the derived vnodes are fully determined by implementation + config + nodes, so storing only the source is sufficient. Legacy v1 (`{:ex_ring_ring, 1, ring}`) is still decoded.

2. **Reconstruction**: decode calls `impl_module.make(nodes, config)` and wraps the result with `Ring.new/3`. Validate that `impl_module` exports `make/2`, `config` is a `%HashConfig{}`, and `nodes` is a list of `%Node{}` before calling. Rationale: avoids arbitrary module calls from untrusted binaries; returns error tuples instead of raising.

3. **Compression default**: `encode/2` keeps `:compress` but defaults it to `false` for v2. Rationale: compact payload needs no compression; users who want smaller files can opt in. v1 decode is unaffected by the option.

4. **Error contract**: all decode paths return `{:ok, ring}` or `{:error, reason}`; no new exception types. The existing unsupported-version and invalid-format branches are retained.

5. **Benchmarks**: add scenarios to `bench/persistence.exs` for compact encode (with and without compression), compact decode, and legacy decode. Rationale: the suite itself documents the trade-off and guards against regressions.

6. **Deterministic node ordering**: `Static.make/2` and `Dynamic.make/2` now sort nodes by key before building. Rationale: rebuild-on-decode must produce a structurally identical ring; original creation order is not retained in the immutable ring, so node insertion order must be canonical. Lookup/collect semantics are unchanged because vnodes are ordered by hash.

7. **Tests**: extend codec tests for v2 round-trip across implementations/weights/phantoms, v1 fixture compatibility, invalid v2 shapes, and compression equivalence. Re-run existing persistence and RingServer tests as integration coverage.

## Risks / Trade-offs

- [Decode slightly slower] → ~18 ms rebuild vs ~15 ms old decode; net round-trip still ~2.6x faster and file I/O smaller. Measured in benchmarks after implementation.
- [Custom atom data] → `:safe` decoding still rejects atoms not loaded in the reader VM; unchanged from v1.
- [Format change] → encoded binaries differ; documented, v1 remains readable.
- [Rebuild cost scales with nodes] → same asymptotic cost as ring creation; acceptable for persistence.

## Migration Plan

1. Update codec with v2 encode/decode and v1 compatibility.
2. Add/update tests and docs.
3. Extend benchmarks, run before/after comparison, run full verification.

## Open Questions

- None.