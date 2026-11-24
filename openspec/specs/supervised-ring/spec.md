# supervised-ring Specification

## Purpose

Wraps an immutable ring in a supervised process that supports health checks, automatic removal of unhealthy nodes, and safe concurrent access.

## Requirements

### Requirement: RingServer process
The system SHALL provide a GenServer-backed ring holder that owns an immutable ring and serializes mutations.

#### Scenario: Start server
- **WHEN** a RingServer is started with an initial ring
- **THEN** it responds to find and collect calls

#### Scenario: Concurrent reads
- **WHEN** multiple processes call find_node concurrently
- **THEN** all receive correct results without locks

### Requirement: Health checks and auto-removal
The system SHALL support pluggable health-check functions and remove nodes that fail health checks.

#### Scenario: Unhealthy node removed
- **WHEN** a node's health check fails repeatedly
- **THEN** it is removed from the ring

#### Scenario: Callback on removal
- **WHEN** a node is removed due to health failure
- **THEN** a configured callback is invoked

### Requirement: Supervision
RingServer SHALL be startable under a Supervisor with a restart strategy.

#### Scenario: Crash restart
- **WHEN** the RingServer process crashes
- **THEN** the supervisor restarts it with the last persisted ring state

#### Scenario: Restart without persistence
- **WHEN** a RingServer without a persist path crashes
- **THEN** the supervisor restarts it with the initial ring provided at startup

### Requirement: Optional durable persistence
The system SHALL support an optional persistence path for a RingServer that loads the ring from disk on startup and saves it on every mutation.

#### Scenario: Load on startup
- **WHEN** a RingServer is started with a persist path pointing to an existing file
- **THEN** it loads the ring from that file instead of the provided ring

#### Scenario: Save on mutation
- **WHEN** a mutation is applied to a RingServer with a persist path
- **THEN** the updated ring is saved to that path

#### Scenario: Missing file falls back
- **WHEN** a RingServer is started with a persist path that does not exist
- **THEN** it uses the provided ring and creates the file on the first mutation

#### Scenario: Manual save and load
- **WHEN** save or load is invoked explicitly on a RingServer
- **THEN** the ring is written to or read from the configured path

### Requirement: State inspection
The system SHALL expose the current ring and node list from the server.

#### Scenario: Get ring
- **WHEN** get_ring is called
- **THEN** the current immutable ring is returned
