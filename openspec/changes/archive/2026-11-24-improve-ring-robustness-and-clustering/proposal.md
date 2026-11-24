# Proposal

## Why

ExRingRing is an early-stage consistent-hash-ring library. A review of the codebase shows the core value-ring is correct and well-tested, but several areas need hardening before it can be trusted in production distributed systems: inconsistent error contracts (some paths raise `KeyError` instead of `ArgumentError`, missing input validation), a few correctness edge cases in the dynamic implementation (weight shrink / phantom promotion), no observability or telemetry, and no fault-tolerance or clustering layer beyond a bare immutable value. The library also lacks process-level supervision and distributed membership, which are prerequisites for "clustering" and "fault tolerant" use.

## What Changes

- **Error handling**: standardize all invalid-input paths to raise `ArgumentError` with the offending term identified; validate ring terms and counts consistently; make `HashAlgorithms.get_algorithm/1` raise `ArgumentError` instead of `KeyError`; add guards for non-list opts and non-integer weights.
- **Correctness**: fix dynamic implementation's virtual-node shrink/remove paths; ensure phantom promotion and weight changes are consistent across static and dynamic; close termination edge cases in `collect_nodes/3`.
- **Performance**: reduce allocations in hash paths (avoid repeated `term_to_binary` where possible), optimize vnode builds/sorts, add fast paths for empty/single-node rings, and document complexity.
- **Observability**: emit `:telemetry` events for ring operations (make/add/remove/find/collect) with measurements and metadata; add optional logging hooks.
- **Fault tolerance**: introduce a supervised `RingServer` (GenServer) holding an immutable ring, with health checks, node failure callbacks, and automatic removal of unhealthy nodes; support pluggable health-check functions.
- **Clustering**: add cluster membership management across BEAM nodes using `:pg`/`:global` (or libcluster-style), with join/leave events, ring rebalancing, and partition-aware behavior.

**BREAKING**: `HashAlgorithms.get_algorithm/1` error type changes from `KeyError` to `ArgumentError`; some previously-accepting inputs (e.g. non-list opts) will now raise.

## Capabilities

### New Capabilities
- `hash-ring`: core consistent-hashing behavior — creation, lookup, collection, membership changes, weights, phantoms, and cross-implementation parity.
- `ring-error-contract`: validation and error contracts for all public and internal entry points.
- `ring-telemetry`: telemetry events and observability hooks for ring operations.
- `supervised-ring`: process-backed ring holder with health checks and fault-tolerant membership.
- `cluster-membership`: distributed cluster membership, join/leave propagation, and rebalancing across BEAM nodes.

### Modified Capabilities
- (none — no existing specs)

## Impact

- Affected code: `lib/ex_ring_ring/**` (all layers), new `lib/ex_ring_ring/supervisor*.ex`, `lib/ex_ring_ring/cluster*.ex`, tests under `test/`.
- APIs: new `ExRingRing.RingServer` and `ExRingRing.Cluster` modules; telemetry dependency added; optional `:telemetry` dep.
- Dependencies: add `:telemetry` (and optionally `:libcluster`); update `mix.exs`.
- Systems: BEAM clustering features require `Node.connect`/`:pg`; single-node usage unaffected.
