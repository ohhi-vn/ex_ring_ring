# Design

## Context

See proposal.md - Why. Coverage was measured with `mix test --cover`. Uncovered lines are enumerated from the generated HTML reports in `cover/`. All changes are tests; no runtime code is modified.

## Goals / Non-Goals

**Goals:**
- Exercise the listed reachable branches deterministically.
- Keep tests isolated (unique temp paths/tables, no global state leakage).
- Record which defensive branches remain intentionally uncovered.

**Non-Goals:**
- Introducing mocking libraries or changing production code for testability.
- Chasing 100% coverage on rescue/PG fallback branches that cannot be triggered reliably without breaking OTP invariants.
- Changing existing test files where a new focused file is clearer.

## Decisions

1. **New focused test files**: `test/unit/persistence_coverage_test.exs` and `test/unit/cluster_coverage_extra_test.exs`. Rationale: keeps existing suite files untouched and groups branch-coverage cases by intent.

2. **Facade coverage**: call each delegate directly with a real ring and a temp file / ETS store, asserting the delegate's return shape. Rationale: `defdelegate` bodies are separate coverage lines and only run when invoked through the facade.

3. **Codec error branches**: build envelopes explicitly with `:erlang.term_to_binary/1`:
   - `{:ex_ring_ring, 2, :anything}` → `{:error, {:unsupported_version, 2}}`
   - `:not_an_envelope` → `{:error, :invalid_format}`
   - non-binary argument → `{:error, {:invalid_input, term}}`
   Rationale: deterministic and independent of future hash behavior.

4. **ETS branches**: `put_ring(table, nil)` clears the row; `get_ring` then returns `{:error, :not_found}`. An unknown table returns `{:error, :no_table}`. Duplicate `EtsStore` `:table` names make `init/1` return `{:stop, reason}`, covering the failure path. Rationale: uses real ETS semantics, no mocks.

5. **File failure branches**:
   - corrupt file → `load/2` returns the decode error (currently an uncovered `error ->` clause)
   - parent path that is a regular file → `File.mkdir_p/1` fails (`mkdir_failed`)
   - target path that is a directory → `File.rename/3` fails (`rename_failed`)
   Rationale: all deterministic on macOS/Linux without permission hacks.

6. **Cluster branches**:
   - `Cluster.start_link()` with no args covers the default-argument clause.
   - `on_join` that raises covers the rescue → `[]` path on `:nodeup`.
   - Two clusters in the shared `:pg` scope make broadcast send to a peer, covering the peer-send branch. Cluster tests use `async: false` because `:pg` is global.
   Rationale: avoids timing-dependent process tricks.

7. **Intentionally uncovered**: `:pg.start` fallback in `ensure_pg_scope/0`, `broadcast/2` rescue, and ETS `create_failed` rescue are defensive-only. They will be listed in the completion summary rather than forced with brittle stubs.

## Risks / Trade-offs

- [Platform-specific errno] → assert on error-tuple shape (e.g. `{:error, {:mkdir_failed, _}}`) rather than the specific atom.
- [PG global state] → cluster coverage module is `async: false` and stops every started process in `on_exit`.
- [Temp file collisions] → unique integer suffixes and `File.rm_rf` in `on_exit`.

## Migration Plan

1. Add the two coverage test files.
2. Run `mix test --cover` and confirm target modules improved.
3. Run full `mix test` and `mix dialyzer` to confirm no behavior changes.

## Open Questions

- None.