# ring-persistence Specification

## Purpose

Enables rings to be serialized, persisted to durable storage, and shared across processes via fast in-memory stores.

## Requirements

### Requirement: Ring codec round-trips
The system SHALL encode a valid ring into a binary and decode it back into an equivalent ring, preserving implementation strategy, configuration, and all nodes.

#### Scenario: Encode then decode
- **WHEN** a valid ring is encoded and the resulting binary is decoded
- **THEN** the decoded ring equals the original ring

#### Scenario: Decode rejects invalid binary
- **WHEN** decode is called with a binary that is not a valid encoded ring
- **THEN** it returns an error tuple and does not raise

#### Scenario: Decode uses safe term decoding
- **WHEN** decode is called with arbitrary or malicious binary input
- **THEN** it returns an error instead of creating new atoms or crashing

#### Scenario: Compression does not change the ring
- **WHEN** the same ring is encoded with compression enabled and disabled
- **THEN** both encodings decode to equivalent rings

### Requirement: Compact serialized format
The system SHALL persist rings as a versioned envelope containing only the implementation module, configuration, and nodes, rebuilding the derived ring state on decode.

#### Scenario: Compact payload
- **WHEN** a ring is encoded with the compact format
- **THEN** the binary does not contain the derived virtual-node state

#### Scenario: Legacy format compatibility
- **WHEN** a binary using the legacy full-state envelope is decoded
- **THEN** an equivalent ring is returned

#### Scenario: Configurable compression
- **WHEN** compression is disabled or enabled for encoding
- **THEN** both binaries decode to the same ring

### Requirement: File store saves and loads rings
The system SHALL save a ring to a file path and load an equivalent ring from that path, creating parent directories as needed.

#### Scenario: Save then load
- **WHEN** a ring is saved to a path and loaded from the same path
- **THEN** the loaded ring equals the original ring

#### Scenario: Atomic write on save
- **WHEN** a save is interrupted or fails midway
- **THEN** any pre-existing file at the target path remains intact

#### Scenario: Load missing file
- **WHEN** load is called for a path that does not exist
- **THEN** it returns an error tuple identifying the missing file

### Requirement: File store bang variants raise
The system SHALL provide bang variants of save and load that raise on failure instead of returning error tuples.

#### Scenario: Save bang raises on invalid path
- **WHEN** save! is called with an unwritable path
- **THEN** it raises an exception

### Requirement: ETS store shares rings across processes
The system SHALL provide an ETS-backed store that holds a ring in a public table, allowing lock-free reads from any process and serialized mutations.

#### Scenario: Cross-process read
- **WHEN** a ring is stored in an ETS store and another process reads it by table name
- **THEN** it receives the same ring without a GenServer call

#### Scenario: Mutation updates table
- **WHEN** a mutation is applied through the store
- **THEN** subsequent reads reflect the updated ring

#### Scenario: Store restart safety
- **WHEN** the owning process exits
- **THEN** the ETS table is removed and readers receive a clear error

### Requirement: Store behaviour is pluggable
The system SHALL define a behaviour for persistence backends so callers can implement custom stores conforming to save and load contracts.

#### Scenario: Custom backend
- **WHEN** a module implements the store behaviour
- **THEN** it can be used wherever a store backend is accepted
