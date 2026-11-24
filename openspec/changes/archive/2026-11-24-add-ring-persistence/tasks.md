# Tasks

## 1. Codec

- [x] 1.1 Create `lib/ex_ring_ring/persistence/codec.ex` with `encode/2`, `decode/1`, `decode!/1` and verify round-trip test passes
- [x] 1.2 Add `test/unit/persistence_codec_test.exs` covering round-trip, invalid input, safe decoding and verify `mix test` passes

## 2. File Store

- [x] 2.1 Create `lib/ex_ring_ring/persistence/file.ex` with `save/3`, `load/2`, `save!/3`, `load!/2` using atomic temp+rename and verify round-trip test passes
- [x] 2.2 Add `test/unit/persistence_file_test.exs` covering save/load, missing file, atomicity, bang variants and verify `mix test` passes

## 3. ETS Store

- [x] 3.1 Create `lib/ex_ring_ring/persistence/ets.ex` low-level helpers and `lib/ex_ring_ring/persistence/ets_store.ex` GenServer and verify compilation
- [x] 3.2 Add RingServer-like mutation API to EtsStore and verify mutations update the table
- [x] 3.3 Add `test/unit/persistence_ets_test.exs` covering cross-process read, mutation propagation, owner exit and verify `mix test` passes

## 4. Store Behaviour and Facade

- [x] 4.1 Create `lib/ex_ring_ring/persistence/store.ex` behaviour and `lib/ex_ring_ring/persistence.ex` facade and verify `mix compile` passes
- [x] 4.2 Add telemetry guards for persistence events and verify no errors when telemetry absent

## 5. RingServer Persistence

- [x] 5.1 Add `:persist_path`/`:persist_async` options to `RingServer.init/1` with load-on-startup and verify existing tests still pass
- [x] 5.2 Add save-on-mutation and `save/1`/`load/2` client functions and verify persistence tests pass
- [x] 5.3 Add `test/unit/ring_server_persistence_test.exs` covering load-on-startup, save-on-mutation, missing file fallback and verify `mix test` passes

## 6. Integration and Docs

- [x] 6.1 Update `guides/architecture.md` persistence section and verify docs build
- [x] 6.2 Run full test suite and dialyzer and verify no regressions