# Spec Delta

## ADDED Requirements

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

## MODIFIED Requirements

### Requirement: Supervision
RingServer SHALL be startable under a Supervisor with a restart strategy.

#### Scenario: Crash restart
- **WHEN** a RingServer process crashes
- **THEN** the supervisor restarts it with the last persisted ring state

#### Scenario: Restart without persistence
- **WHEN** a RingServer without a persist path crashes
- **THEN** the supervisor restarts it with the initial ring provided at startup