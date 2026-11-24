# Design

## Context

See proposal.md - Why. Rings are immutable `%Ring{}` structs containing an implementation module, implementation state, and `HashConfig`. The implementation state is plain Elixir data (maps, tuples, gb_trees), so serialization is straightforward with `:erlang.term_to_binary/2`. Existing tests treat rings as values and compare with `==/2`.

## Goals / Non-Goals

**Goals:**
- Provide a versioned, safe codec for rings.
- Provide durable file storage with atomic writes.
- Provide an ETS-backed store for lock-free cross-process reads.
- Make RingServer optionally durable without changing default behavior.
- Keep the dependency footprint at zero (stdlib only).

**Non-Goals:**
- Database-backed stores (Postgres/Redis) — deferred; behaviour allows custom impls.
- Compression tuning beyond `:erlang.term_to_binary` `:compressed` option.
- Distributed consensus / replication of persisted state across BEAM nodes.
- Migrating old on-disk formats (version 1 only; future versions add migration).

## Decisions

1. **Codec envelope**: encode `{:ex_ring_ring, 1, ring}` via `:erlang.term_to_binary/2` (with optional `:compressed`). Decode with `:erlang.binary_to_term/2` using `[:safe]` to prevent atom creation, then pattern-match the envelope and validate `Ring.is_ring/1`. Rationale: safe against untrusted input, versioned for forward compat, no new deps. Alternative: custom binary format — rejected: unnecessary complexity for immutable structs.

2. **File store atomicity**: write to a unique temp file in the same directory, then `File.rename/2` (atomic on POSIX). Create parent dirs with `File.mkdir_p/1`. On any failure, remove the temp file and return `{:error, reason}`. Rationale: prevents partial/corrupt target files. Alternative: direct `File.write/3` — rejected: corrupts on crash.

3. **ETS store shape**: a GenServer owns a `:named_table`, `:public`, `read_concurrency: true` ETS table holding a single `{:ring, ring}` row. Reads call `:ets.lookup_element/3` directly on the table name (no GenServer hop). Mutations go through `GenServer.call/2`, update the table, and reply. Table name defaults to the server's registered name or a unique atom. Rationale: lock-free reads as required; serialized writes. Alternative: store in GenServer state only — rejected: defeats ETS purpose.

4. **RingServer persistence**: add `:persist_path` (string path or nil) and `:persist` (boolean, default derived from path). On `init/1`, if path exists and loads OK, use loaded ring; else use provided ring. After each successful mutation, if path configured, save asynchronously via `Task.start/1` (or sync? use sync for correctness on tests; make configurable). Provide `save/1` and `load/2` client functions. Rationale: opt-in, backward compatible. Async saves risk losing last write on crash; default to synchronous save for durability, with `:persist_async` option for performance. Alternative: always async — rejected: durability promise.

5. **Module layout**:
   - `ExRingRing.Persistence` — facade delegating to submodules; also re-exports codec.
   - `ExRingRing.Persistence.Codec`
   - `ExRingRing.Persistence.File`
   - `ExRingRing.Persistence.Ets` — low-level ETS helpers (create/put/get/delete) operating on table names.
   - `ExRingRing.Persistence.EtsStore` — GenServer owner with RingServer-like API.
   - `ExRingRing.Persistence.Store` — behaviour (`save/2`, `load/1`, `delete/1` with `store_ref`).
   Rationale: mirrors existing layering; facade keeps public API tidy.

6. **Error contract**: follow existing convention — return `{:ok, _}`/`{:error, reason}` from fallible functions; bang variants raise; invalid rings raise `ArgumentError` in codec encode. ETS read of missing table returns `{:error, :not_found}`.

7. **Telemetry**: emit `[:ex_ring_ring, :persist, :save]` and `[:ex_ring_ring, :persist, :load]` with measurements `%{byte_size: ...}` and metadata `%{backend: ...}` when `:telemetry` available, guarded by `Code.ensure_loaded?(:telemetry)`.

## Risks / Trade-offs

- [term_to_binary portability] → Encoded binaries are BEAM-term format; not portable to non-BEAM consumers. Acceptable for this library; JSON codec deferred.
- [ETS table lifetime] → Table dies with owner; readers get `:undefined_table` (caught and returned as error). Documented.
- [Synchronous saves slow mutations] → Default sync for durability; `:persist_async` opt-in for performance.
- [Large rings] → term_to_binary of huge rings may be slow; no streaming. Acceptable for v1.
- [Safe decoding] → `binary_to_term/2` with `:safe` rejects unknown atoms; our own terms use existing atoms, so round-trip works.

## Migration Plan

1. Add new modules under `lib/ex_ring_ring/persistence/`.
2. Update RingServer with persistence option.
3. Add tests for codec, file, ETS, RingServer persistence.
4. Update guides (persistence section) and README.

## Open Questions

- None. All decisions resolved above.