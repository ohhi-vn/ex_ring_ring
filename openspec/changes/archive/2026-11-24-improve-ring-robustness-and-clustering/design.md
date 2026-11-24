# Design

## Context

ExRingRing is a value-based consistent-hash-ring library with clean architecture (domain/application/infrastructure). Rings are immutable structs; reads are lock-free. Current implementations: Static (sorted tuple + binary search) and Dynamic (gb_trees). See proposal.md for motivation.

## Goals / Non-Goals

**Goals:**
- Standardize error contracts (ArgumentError) across all entry points.
- Fix dynamic implementation correctness (weight shrink, phantom promotion).
- Add telemetry events for core operations.
- Introduce an optional supervised RingServer process with health checks.
- Introduce cluster membership management across BEAM nodes.

**Non-Goals:**
- Replacing the immutable-value model; RingServer wraps, not replaces, the value ring.
- Supporting non-BEAM clustering (Kubernetes-style) in this change; only BEAM node clustering.
- Full libcluster integration as a hard dependency; provide adapters instead.

## Decisions

1. **Error contract**: Use `ArgumentError` everywhere for invalid configuration/input; `KeyError` only internally where unavoidable. Rationale: matches existing public API promise and tests; consistent with Elixir conventions for programmer errors.

2. **Validation location**: Validate in use cases and infrastructure helpers, not just domain, so all paths (including direct impl calls in tests) are covered. Rationale: tests call impl modules directly.

3. **Telemetry dependency**: Make `:telemetry` an optional dependency with `Code.ensure_loaded?` guards; emit via `:telemetry.execute/3` only if available. Rationale: keeps core library dependency-free for simple users.

4. **RingServer**: GenServer holding ring in state; reads via `handle_call` (or ETS for hot path); mutations serialized. Health checks run on a configurable interval via `Process.send_after`. Auto-removal triggers callback. Rationale: simplest correct approach; ETS optimization deferred.

5. **Clustering**: Use `:pg` (OTP 23+) for process groups and `Node.monitor`/`net_kernel` events for membership. On join, add remote nodes' ring members; on leave, remove. Reconciliation via periodic full sync. Rationale: avoids hard dependency on libcluster; works on standard BEAM.

6. **Partition handling**: Retain last-known membership; on reconnect, full re-sync and dedup by node key. Rationale: simple and correct enough; CRDTs deferred.

7. **Performance**: Cache `term_to_binary`? Items vary; no caching. Optimize vnode build using `Enum.sort_by` with key extraction; add fast paths for empty/single node. Rationale: measurable gains without complexity.

## Risks / Trade-offs

- [Clustering complexity] → Scope membership to BEAM nodes only; provide clear single-node fallback.
- [Telemetry optional] → Guard all emit calls; tests must cover both paths.
- [RingServer restart loses in-memory health state] → Persist ring to disk optionally; default in-memory with restart from initial ring.
- [Breaking change in get_algorithm] → Update tests and docs; provide migration note.

## Migration Plan

1. Add `:telemetry` to optional deps.
2. Implement error contract changes; update tests.
3. Fix dynamic correctness; add parity tests.
4. Add RingServer and Cluster modules.
5. Update docs and guides.

## Open Questions

- Should RingServer persist ring state to disk? Deferred to follow-up; default in-memory.
- libcluster adapter scope? Deferred; provide manual join API first.
