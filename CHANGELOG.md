# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

> ExRingRing is experimental and under active development.

## [0.3.0] - 2026-11-24

### Added

- Persistence subsystem (`ExRingRing.Persistence`): versioned codec, atomic file
  store, ETS-backed store with lock-free reads, and a pluggable store behaviour.
- Durable `RingServer` via `:persist_path` / `:persist_async`, with load-on-startup,
  save-on-mutation, and explicit `save/1` / `load/2`.
- Optional telemetry events for ring and persistence operations.
- Cluster membership management across BEAM nodes, with join/leave propagation
  and single-node fallback.
- Benchee benchmark suites for persistence, 1–5 node scaling, a deterministic
  60% read / 40% write workload over 100,000 keys, and sync/async persistence
  latency (`mix bench`, `mix bench.mixed`, `mix bench.sync`).
- New persistence guide and executable examples in module docs.

### Changed

- Standardized invalid-input handling to `ArgumentError` across public APIs,
  with validation of algorithms, implementations, counts, and node terms.
- Compact v2 codec format: only implementation, config, and nodes are serialized
  (~10 KB vs ~282 KB for a 100-node ring). Legacy v1 files remain readable;
  compression is now opt-in via `compress: true`.
- Static rings cache per-node virtual nodes, so membership updates only re-hash
  changed nodes. Node order is canonicalized for deterministic reconstruction.
  The 5-node `add_node/2` cost dropped from ~876 µs to ~359 µs.
- Documentation restructured into a concise README plus focused guides for
  configuration, strategies, architecture, and persistence.

### Fixed

- Dynamic ring edge cases for virtual-node weight shrink and phantom promotion.
- `collect_nodes/3` termination behavior in the dynamic implementation.
- Expanded test coverage across persistence, clustering, and workload/fault-tolerance
  scenarios; overall coverage is ~97%.

## [0.2.0] - 2026-08-25

### Added

- Configuration guide covering hash algorithms, virtual nodes, weights, and
  phantom nodes.
- Expanded unit and parity test suite, including collision-heavy and randomized
  ownership checks.

### Changed

- Invalid configuration now raises `ArgumentError` with the offending term,
  covering algorithms, implementations, counts, option shapes, and node terms.
- Lookups on empty or all-phantom rings return `:error` / `[]` instead of raising.
- Node weight handling: positive weights always receive at least one virtual
  node, and zero-weight phantom bookkeeping was corrected on add/remove/replace.

### Fixed

- Phantom-node count drift when replacing or removing nodes.
- Dynamic ring virtual-node updates on weight changes.

## [0.1.1] - 2026-07-27

### Changed

- Updated package description and documentation links to reflect the
  Clean Architecture design.

## [0.1.0] - 2026-07-27

### Added

- Initial consistent hash ring implementation with Clean Architecture layers
  (domain, application, infrastructure).
- Virtual nodes, weighted nodes, and zero-weight phantom/standby nodes.
- Hash algorithms: MD5, SHA, SHA256, CRC32, and `phash2`.
- Static (sorted tuple) and Dynamic (balanced tree) ring implementations with
  identical lookup results.
- Public API for creating rings, finding nodes, collecting replicas, and
  changing membership.

[0.3.0]: https://github.com/ohhi-vn/ex_ring_ring/releases/tag/v0.3.0
[0.2.0]: https://github.com/ohhi-vn/ex_ring_ring/releases/tag/v0.2.0
[0.1.1]: https://github.com/ohhi-vn/ex_ring_ring/releases/tag/v0.1.1
[0.1.0]: https://github.com/ohhi-vn/ex_ring_ring/releases/tag/v0.1.0
