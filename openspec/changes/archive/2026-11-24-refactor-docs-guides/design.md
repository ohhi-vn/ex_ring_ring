# Design

## Context

See proposal.md - Why. Current docs: a 60-line README, four guides (584 lines total) with overlapping installation/tutorial content, and `@doc` examples in only a subset of public modules. The project already runs doctests (`mix test` reports 5 doctests) and uses ExDoc with `README.md` + `guides/` as extras.

## Goals / Non-Goals

**Goals:**
- One canonical place for each topic (install, basics, config, strategies, persistence).
- Every fenced `elixir` example in guides is self-contained and copy-pasteable.
- Public API examples live as doctests so they are verified by CI.
- Consistent heading structure and cross-links.

**Non-Goals:**
- Changing the public API or runtime behavior.
- Translating docs or adding video/diagrams.
- Rewriting OpenSpec artifacts.

## Decisions

1. **README as landing page**: keep features, install, one end-to-end example, and a guide index; move tutorials into guides. Rationale: avoids the current duplication of install/basic usage in README and getting_started.

2. **Guide structure**: `getting_started` (linear tutorial), `configuration` (reference + worked examples), `implementation_strategies` (comparison + parity), `persistence` (new). Each guide opens with a one-paragraph "what you'll learn" and ends with "next steps" links. Rationale: predictable navigation.

3. **Doctest placement**: add examples to `@doc` blocks of `ExRingRing` (lookup/collect), `ExRingRing.Persistence`, `.Codec`, `.File`, `.EtsStore`, and `RingServer`. Use `iex>` prompts with deterministic assertions (e.g., `is_ring/1`, `get_node_count/1`, `match?`) rather than relying on hash-specific node keys. Rationale: deterministic across algorithms/versions; the existing docs already use this style.

4. **Guide example verification**: add `test/docs_guide_examples_test.exs` that reads each Markdown guide, extracts fenced `elixir` blocks, and runs `Code.string_to_quoted!` on each block to guarantee syntactic validity. Blocks relying on external state (file paths, processes, variables from earlier blocks) are marked with an HTML comment `<!-- noverify -->` immediately before the fence and skipped. Rationale: catches stale APIs/syntax without turning docs into a test harness; avoids brittle evaluation of stateful examples.

5. **ExDoc extras**: update `mix.exs` `docs.extras` to include the new `guides/persistence.md` if not already covered by a glob. Rationale: new guide must appear in generated docs.

6. **No new dependencies**: use `Code.string_to_quoted!/1` from stdlib.

## Risks / Trade-offs

- [Doctest brittleness] → use deterministic predicates, not concrete hash outputs; pin algorithm where an example must be stable.
- [Stateful guide blocks] → mark with `<!-- noverify -->` and skipped by verification test; documented convention.
- [Docs drift] → verification test + doctests in `mix test` catch most regressions.
- [Large diff] → keep each guide's topic unchanged beyond restructuring; no behavior claims added.

## Migration Plan

1. Restructure README and guides.
2. Add doctests to public modules.
3. Add guide-example verification test.
4. Run `mix test`, `mix docs`, and `mix format --check-formatted`.

## Open Questions

- None.