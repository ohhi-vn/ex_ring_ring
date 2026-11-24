# Tasks

## 1. Support Helpers

- [x] 1.1 Add a 100K-item key pool and mixed-workload state helpers to `bench/support.exs`; verify they compile

## 2. Mixed Workload Suite

- [x] 2.1 Add `bench/mixed.exs` with a deterministic 60% read / 40% write scenario across 1–5 node static/dynamic inputs; verify smoke run completes

## 3. Sync Latency Suite

- [x] 3.1 Add `bench/sync.exs` measuring add/remove latency in-memory, with sync persistence, and with async persistence; verify smoke run completes

## 4. Integration and Docs

- [x] 4.1 Add `bench.mixed` / `bench.sync` aliases and require both suites from `bench/benchmarks.exs`; verify combined smoke run completes
- [x] 4.2 Update `test/bench_scripts_test.exs` for the new script count and verify `mix test` passes
- [x] 4.3 Update `bench/README.md` and `guides/implementation_strategies.md` with workload descriptions; verify guide-example test passes
- [x] 4.4 Run full `mix bench.mixed` and `mix bench.sync`, `mix test`, `mix dialyzer`, and `mix format --check-formatted`; verify no regressions