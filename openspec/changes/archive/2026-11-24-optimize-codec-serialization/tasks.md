# Tasks

## 1. Codec v2

- [x] 1.1 Implement v2 compact encoding (`impl_module`, config, nodes) with `:compress` defaulting to false; verify round-trip tests pass
- [x] 1.2 Implement v2 decode with validation and ring reconstruction; verify static/dynamic and weighted/phantom rings round-trip
- [x] 1.3 Keep v1 decode compatibility and existing error branches; verify legacy fixture and invalid-input tests pass

## 2. Tests and Docs

- [x] 2.1 Add tests for compression equivalence and v2 error cases; verify `mix test` passes
- [x] 2.2 Update `guides/persistence.md` for the compact format and compression option; verify guide-example test passes

## 3. Benchmarks and Verification

- [x] 3.1 Add compact/legacy codec scenarios to `bench/persistence.exs` and verify smoke run completes
- [x] 3.2 Run `mix bench.persistence` and record before/after encode, decode, and file.save numbers
- [x] 3.3 Run full `mix test`, `mix dialyzer`, `mix format --check-formatted`, and `mix docs`; verify no regressions