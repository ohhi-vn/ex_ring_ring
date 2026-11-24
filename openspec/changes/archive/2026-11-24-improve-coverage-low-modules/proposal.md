# Proposal

## Why

Coverage report shows five modules below the 85% threshold: Cluster (55.70%), Telemetry (71.43%), RemoveNodes (80%), CreateRing (81.25%), RingServer (85.45%). Adding targeted tests for uncovered branches will bring them to threshold and lock in existing behavior.

## What Changes

- Add tests covering uncovered branches in Cluster, Telemetry, RemoveNodes, CreateRing, and RingServer.
- No production code behavior changes; tests only.

## Capabilities

### New Capabilities
- (none)

### Modified Capabilities
- (none)

## Impact

- Affected code: `test/` only.
