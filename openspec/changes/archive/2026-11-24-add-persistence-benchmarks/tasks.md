# Tasks

## 1. Benchmark Tooling Setup

- [x] 1.1 Add `{:benchee, "~> 1.3", only: :dev}` and `bench`, `bench.persistence`, `bench.scale` aliases to `mix.exs`; verify `mix deps.get` succeeds
- [x] 1.2 Add `bench/support.exs` with unique temp-dir, node/ring fixture, and cleanup helpers; verify it compiles when required

## 2. Persistence Suite

- [x] 2.1 Add `bench/persistence.exs` covering codec encode/decode, file save/load, and ETS put/get; verify smoke run completes
- [x] 2.2 Add RingServer persistence scenarios (synchronous and `:persist_async`) to the persistence suite; verify smoke run completes

## 3. Scaling Suite

- [x] 3.1 Add `bench/scale.exs` with inputs for 1–5 nodes across static and dynamic strategies; verify smoke run completes
- [x] 3.2 Add in-memory update and persisted-update scenarios to the scaling suite; verify smoke run completes

## 4. Entrypoint, Docs, Verification

- [x] 4.1 Add `bench/benchmarks.exs` entrypoint requiring both suites and `bench/README.md` usage guide; verify `mix bench --help` or equivalent runs
- [x] 4.2 Add `test/bench_scripts_test.exs` parsing all benchmark scripts; verify `mix test` passes
- [x] 4.3 Run full `mix test`, `mix format --check-formatted`, and a short smoke run of each suite; verify no regressions