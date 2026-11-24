# Design

## Context

Test-only change. Production code unchanged. See proposal.md.

## Goals / Non-Goals

**Goals:**
- Add workload and fault-tolerance tests covering high-volume and failure scenarios.
- Keep tests deterministic and fast (async where possible).

**Non-Goals:**
- Changing production behavior or APIs.

## Decisions

- Use ExUnit with async: true where stateless.
- Use seeded pseudo-random data for reproducibility.
- Add tests under test/unit/ and test/integration/ (integration tagged).

## Risks / Trade-offs

- Workload tests may be slower; keep counts modest (thousands, not millions).
