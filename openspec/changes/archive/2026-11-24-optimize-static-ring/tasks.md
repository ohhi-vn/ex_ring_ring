# Tasks

## 1. Static Implementation

- [x] 1.1 Add `vnodes_by_key` cache to `Static` state and update `make/2` to populate it; verify existing tests pass
- [x] 1.2 Make `add_nodes/2` compute vnodes only for changed nodes and rebuild the tuple from cache; verify add/remove tests pass
- [x] 1.3 Prune the cache in `remove_nodes/2` and keep tuple filtering; verify churn tests pass

## 2. Correctness

- [x] 2.1 Add a test comparing cached-ring lookups to a freshly built ring after add/remove churn; verify `mix test` passes
- [x] 2.2 Run parity and collision suites; verify static and dynamic still agree

## 3. Benchmarks and Docs

- [x] 3.1 Add `find_node` and `collect_nodes(3)` scenarios for 1–5 nodes to `bench/scale.exs`; verify smoke run completes
- [x] 3.2 Update `guides/implementation_strategies.md` with measured read/write trade-offs and the cache memory note; verify guide-example test passes
- [x] 3.3 Run `mix bench.scale` and record before/after static update and read numbers
- [x] 3.4 Run full `mix test`, `mix dialyzer`, `mix format --check-formatted`, and `mix docs`; verify no regressions