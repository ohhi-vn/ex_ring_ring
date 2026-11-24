# Tasks

## 1. README and Guide Structure

- [x] 1.1 Refactor README into a concise landing page with install, one example, and guide index; verify links resolve
- [x] 1.2 Add `guides/persistence.md` covering codec, file, ETS, and RingServer persistence; verify all fenced blocks are self-contained

## 2. Guide Refactors

- [x] 2.1 Restructure `guides/getting_started.md` into a linear progressive tutorial; verify guide-example test passes
- [x] 2.2 Restructure `guides/configuration.md` with canonical options table, worked weight/phantom examples, telemetry and persistence examples; verify guide-example test passes
- [x] 2.3 Restructure `guides/implementation_strategies.md` with decision table and verified parity example; verify guide-example test passes

## 3. Runnable Doctests

- [x] 3.1 Add deterministic doctests to `ExRingRing` public API examples and verify `mix test` doctests pass
- [x] 3.2 Add doctests to persistence public modules (`Persistence`, `Codec`, `File`, `EtsStore`) and verify `mix test` doctests pass
- [x] 3.3 Add doctests to `RingServer` and verify `mix test` doctests pass

## 4. Verification and Docs Build

- [x] 4.1 Add `test/docs_guide_examples_test.exs` that extracts and parses fenced elixir blocks from all guides, honoring `<!-- noverify -->`; verify it passes
- [x] 4.2 Update `mix.exs` docs extras to include the persistence guide and verify `mix docs` succeeds
- [x] 4.3 Run `mix format --check-formatted`, full `mix test`, and `mix docs` and verify no regressions