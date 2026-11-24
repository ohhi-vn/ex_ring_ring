# Tasks

## 1. Facade Coverage

- [x] 1.1 Add `test/unit/persistence_coverage_test.exs` covering every `ExRingRing.Persistence` delegate and verify `mix test` passes

## 2. Persistence Branch Coverage

- [x] 2.1 Cover Codec unsupported-version, invalid-format, and non-binary error branches; verify tests pass
- [x] 2.2 Cover ETS `put_ring/2` nil, missing-row, unknown-table, and duplicate-table store-init branches; verify tests pass
- [x] 2.3 Cover EtsStore pid-based reads, node listing, bulk mutations, and named/explicit table options; verify tests pass
- [x] 2.4 Cover File corrupt-load, mkdir-failed, and rename-failed branches; verify tests pass

## 3. Cluster Branch Coverage

- [x] 3.1 Add `test/unit/cluster_coverage_extra_test.exs` covering zero-arg start, raising `on_join`, and PG peer broadcast; verify tests pass

## 4. Verification

- [x] 4.1 Run `mix test --cover` and verify the listed modules' coverage improved
- [x] 4.2 Run full `mix test`, `mix dialyzer`, and `mix format --check-formatted`; verify no regressions