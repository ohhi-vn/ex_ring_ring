# Design

## Context

See proposal.md - Why. The project has no benchmark tooling today. Persistence APIs are pure functions or GenServer calls, so they can be measured without touching production code. Benchee is the chosen harness; it must stay out of the shipped package and test environment.

## Goals / Non-Goals

**Goals:**
- Reproducible commands for measuring every persistence path.
- A scaling series from 1 to 5 nodes covering ring updates with and without persistence.
- No repository pollution from temp files or lingering processes.
- Scripts that stay syntactically valid and easy to run locally.

**Non-Goals:**
- CI performance gating or hard latency thresholds.
- Benchmarking cluster/PG propagation or network I/O.
- Shipping benchmark files in the Hex package (`bench/` is not in `package.files`).

## Decisions

1. **Dependency**: add `{:benchee, "~> 1.3", only: :dev}`. Rationale: dev-only keeps it out of releases/tests; no mocking or custom harness needed. Alternative: hand-rolled timing scripts — rejected: less reliable statistics and no input comparison.

2. **Layout**:
   - `bench/support.exs` — `BenchSupport` with unique temp dir creation, node/ring fixtures, and cleanup.
   - `bench/persistence.exs` — Benchee suite for codec, file, ETS, and RingServer persistence.
   - `bench/scale.exs` — Benchee suite keyed by node count 1..5.
   - `bench/benchmarks.exs` — entrypoint that requires both suites.
   - `bench/README.md` — usage and interpretation.
   Rationale: small, composable scripts with one shared helper.

3. **Isolation via Benchee hooks**: each scenario uses `before_each/1` to create a unique temp path (and server where needed) and `after_each/1` to stop servers and delete files. Rationale: prevents benchmark iterations from sharing state or leaving artifacts.

4. **Persistence suite scenarios**:
   - `codec.encode`, `codec.decode`
   - `file.save`, `file.load`
   - `ets.put_ring`, `ets.get_ring`
   - `ring_server.add_node(persist sync)` and `ring_server.add_node(persist async)`
   All operate on the same ring fixture for comparability. Rationale: one fixture makes cross-backend numbers meaningful.

5. **Scaling suite**: inputs named `"static_1" … "static_5"` and `"dynamic_1" … "dynamic_5"`, each a prebuilt ring. Scenarios:
   - `ring.add_node` (in-memory baseline)
   - `ring_server.add_node + persist` (durable write path)
   Each call starts from the input ring, so iterations do not accumulate nodes. Rationale: isolates the cost of updates at each size.

6. **Mix aliases**: `bench`, `bench.persistence`, `bench.scale`. Rationale: discoverable, matches existing `cover`/`quality` alias style.

7. **Verification**: add `test/bench_scripts_test.exs` that parses every `bench/*.exs` with `Code.string_to_quoted!/1`; run each script once with short Benchee settings (`time: 0.1, warmup: 0.05`) via an env flag `BENCH_SMOKE=1` to confirm they execute. Rationale: catches syntax errors and API drift without long CI runs.

## Risks / Trade-offs

- [Benchee only in dev] → benchmarks cannot run in `:test`; the parse test avoids needing Benchee at test time.
- [File I/O noise] → use temp dirs on local disk and report relative comparisons, not absolute claims.
- [RingServer processes] → every server started in `before_each` is stopped in `after_each`.
- [Dev dependency churn] → lockfile update is expected; no runtime impact.

## Migration Plan

1. Add Benchee dep and aliases; run `mix deps.get`.
2. Add support module, suites, entrypoint, README.
3. Add parse test; run smoke execution and full test suite.

## Open Questions

- None.