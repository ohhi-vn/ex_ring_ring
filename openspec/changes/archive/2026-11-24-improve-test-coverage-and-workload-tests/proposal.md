# Proposal

## Why

The existing test suite covers unit behavior well but lacks workload (high-volume, randomized) and fault-tolerance (crash, restart, health-check, partition) scenarios. Improving coverage here increases confidence in the robustness and clustering work already implemented and catches regressions under load.

## What Changes

- Add workload tests: high-volume find/collect/add/remove across both implementations with parity checks.
- Add fault-tolerance tests: RingServer crash/restart, health-check removal, cluster join/leave under load.
- Add property-based/randomized tests for ownership invariants.
- Improve coverage reporting configuration and thresholds.
- No production code behavior changes; tests only.

## Capabilities

### New Capabilities
- (none)

### Modified Capabilities
- (none)

## Impact

- Affected code: `test/` only; possibly `mix.exs` coverage config.
- No API changes.
