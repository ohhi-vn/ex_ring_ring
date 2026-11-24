# hash-ring Specification

## Purpose

Provides consistent hashing over an immutable ring of weighted nodes, supporting lookup, replication collection, and membership changes with identical results across implementations.

## Requirements

### Requirement: Ring creation from nodes or keys
The system SHALL create a ring from a list of nodes or keys with configurable algorithm, virtual node count, max hash byte size, and implementation strategy.

#### Scenario: Create from keys
- **WHEN** a user calls make_from_keys with a list of keys
- **THEN** a valid ring is returned containing one node per key

#### Scenario: Phantom nodes are tracked but unreachable
- **WHEN** a node with weight 0 is added
- **THEN** it is counted in get_node_count but never returned by find_node or collect_nodes

### Requirement: Deterministic node lookup
The system SHALL return the same node for the same item and ring across calls and implementations.

#### Scenario: Repeated lookup
- **WHEN** find_node is called twice with the same item
- **THEN** both calls return the same node

#### Scenario: Empty ring lookup
- **WHEN** find_node is called on an empty or all-phantom ring
- **THEN** it returns :error without raising

### Requirement: Replication collection
The system SHALL collect up to N distinct nodes in priority order, capping at the number of reachable nodes.

#### Scenario: Count exceeds ring size
- **WHEN** collect_nodes is called with a count larger than the number of reachable nodes
- **THEN** it returns all reachable nodes exactly once

#### Scenario: Zero or negative count
- **WHEN** collect_nodes is called with 0 or a negative count
- **THEN** it returns an empty list

### Requirement: Membership changes preserve hashing
Adding or removing a node SHALL only remap the fraction of keys owned by affected nodes, and static and dynamic implementations SHALL agree.

#### Scenario: Add node
- **WHEN** a node is added to an existing ring
- **THEN** find_node results for unaffected keys remain unchanged

#### Scenario: Remove absent key
- **WHEN** remove_node is called with a key not present
- **THEN** the ring is unchanged

### Requirement: Weighted virtual nodes
A positive weight SHALL yield at least one virtual node; weight changes on re-add SHALL be reflected in routing.

#### Scenario: Fractional weight
- **WHEN** a node has weight 0.0001
- **THEN** it still receives at least one virtual node and is reachable

#### Scenario: Weight shrink on re-add
- **WHEN** a node is re-added with a lower weight
- **THEN** its virtual node count decreases and routing matches a freshly built ring

### Requirement: Cross-implementation parity
Static and dynamic implementations SHALL produce identical find_node and collect_nodes results for the same nodes and configuration.

#### Scenario: Parity under churn
- **WHEN** the same sequence of add/remove operations is applied to both implementations
- **THEN** find_node results agree for all sampled items
