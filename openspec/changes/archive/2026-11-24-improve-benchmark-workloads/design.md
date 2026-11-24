# Design

## Context

See proposal.md - Why. Existing suites (`persistence.exs`, `scale.exs`) measure isolated operations with tiny key samples. The new suites must model a mixed workload and the cost of persisting membership changes, using 100K distinct keys so lookups exercise a realistic spread across the hash space.

## Goals / Non-Goals

**Goals:**
- Reproducible 60/40 read/write benchmark with a deterministic operation mix.
- Measure add/remove latency including persistence sync, with an in-memory baseline.
- Use 100K distinct item keys for all reads.
- Keep suites fast enough for a smoke run and documentable.

**Non-Goals:**
- Making Benchee itself support weighted scenarios (we implement the mix in the scenario function).
- Measuring asynchronous background write completion (documented as call-return latency only).
- Changing runtime code.

## Decisions

1. **Shared 100K item pool**: `BenchSupport.items/1` builds a tuple of 100,000 `"item_N"` keys once; reads pick `elem(items, rem(counter, 100_000))`. Rationale: O(1) selection, deterministic coverage of the whole pool, no per-iteration allocation.

2. **60/40 mix**: a scenario function keeps a counter in its state and performs a read when `rem(counter, 5) < 3`, otherwise a write. Rationale: exactly 3 reads per 5 operations; deterministic and independent of PRNG seeding.

3. **Stable ring during writes**: each write does `add_node(extra)` followed by `remove_node(extra_key)` on the input ring, so the ring size does not drift across iterations. Rationale: isolates operation cost without changing the benchmark input.

4. **Sync suite**: separate suites for add and remove. Each compares in-memory ring mutation, `RingServer` with synchronous `persist_path`, and `persist_async`. The measured value is the latency until the call returns. Rationale: clear comparison of the persistence tax on membership changes.

5. **Inputs**: reuse the 1–5 node static/dynamic ring inputs from `scale.exs`. Rationale: keeps results comparable across suites.

6. **Aliases/entrypoint**: add `bench.mixed` and `bench.sync`; require both from `benchmarks.exs`. Update the parse test's expected script count.

7. **Docs**: describe the workload ratios, item pool, and what the sync numbers do and do not include.

## Risks / Trade-offs

- [100K tuple memory] → a few MB, acceptable; created once per script run.
- [Write path adds+removes] → measures two mutations per "write" sample; document that the reported write cost includes both.
- [Async persistence] → call returns before the file write finishes; documented explicitly.
- [Benchmark runtime] → full runs take longer; `BENCH_SMOKE=1` remains available.

## Migration Plan

1. Extend `BenchSupport` with the item pool and mixed-state helpers.
2. Add `mixed.exs` and `sync.exs`; wire aliases and entrypoint.
3. Update docs/parse test; run smoke and full verification.

## Open Questions

- None.