# Proposal

## Why

ExRingRing rings are immutable in-memory values. The supervised `RingServer` spec already promises restart "with the last persisted ring state", but no persistence layer exists, so a crash or restart always loses membership changes (health-check removals, joins/leaves). There is also no way to share a ring across processes cheaply or to save/restore rings between runs. Persistence is the prerequisite for durable clustering and restart-friendly supervision.

## What Changes

- **New persistence subsystem** (`ExRingRing.Persistence`): a codec for encoding/decoding rings, a file store with atomic writes, an ETS-backed store for fast concurrent reads, and a pluggable store behaviour.
- **Codec**: serialize a `Ring` to/from binary using `:erlang.term_to_binary/2` with a versioned envelope; validate the decoded term is a valid ring; safe decoding (`binary_to_term/2` with `:safe`).
- **File store**: `save/3`, `load/2`, `save!/3`, `load!/2` with atomic temp-file + rename, parent directory creation, and clear error tuples.
- **ETS store**: a GenServer-owned public ETS table holding the current ring, exposing lock-free reads (`get_ring/1` on a table name) plus serialized mutations mirroring the RingServer API.
- **RingServer integration**: new `:persist_path` option loads the ring from disk on init (falling back to the provided ring) and saves on every mutation when configured; new `save/1`/`load/2` helpers. Restart-friendly state becomes durable.
- **Telemetry**: emit optional persistence events (save/load) consistent with existing telemetry contract.

**BREAKING**: none — all additions are opt-in; existing RingServer behavior unchanged when options omitted.

## Capabilities

### New Capabilities
- `ring-persistence`: codec, file store, ETS store, and store behaviour for serializing, saving, loading, and sharing rings.

### Modified Capabilities
- `supervised-ring`: RingServer gains optional `:persist_path` (and related) option and durable restart behavior.

## Impact

- Affected code: new `lib/ex_ring_ring/persistence/**` modules, `lib/ex_ring_ring/ring_server.ex`, new tests under `test/unit/persistence_*_test.exs`.
- APIs: new public modules `ExRingRing.Persistence`, `.Codec`, `.File`, `.Ets`, `.EtsStore`, `.Store`; new RingServer options/functions.
- Dependencies: none new (uses stdlib `:ets`, `File`, `:erlang`).
- Systems: file I/O and ETS; single-node and clustered usage unaffected unless opted in.