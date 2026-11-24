# cluster-membership Specification

## Purpose

Manages ring membership across a BEAM cluster, propagating node join and leave events and rebalancing the ring on topology changes.

## Requirements

### Requirement: Cluster join and leave
The system SHALL detect when a BEAM node joins or leaves the cluster and update ring membership accordingly.

#### Scenario: Node joins
- **WHEN** a new BEAM node connects
- **THEN** its nodes are added to the ring and members are notified

#### Scenario: Node leaves
- **WHEN** a BEAM node disconnects
- **THEN** its nodes are removed from the ring

### Requirement: Event propagation
Membership changes SHALL be broadcast to subscribers via PubSub or :pg.

#### Scenario: Subscriber notification
- **WHEN** membership changes
- **THEN** subscribed processes receive a membership-changed message

### Requirement: Partition awareness
The system SHALL tolerate network partitions by retaining last-known membership and reconciling on reconnect.

#### Scenario: Partition heal
- **WHEN** a partition heals
- **THEN** membership is reconciled without duplicate nodes

### Requirement: Single-node mode
The system SHALL operate without a cluster when only one node is running.

#### Scenario: Single node
- **WHEN** no peers are connected
- **THEN** the ring operates normally with local nodes only
