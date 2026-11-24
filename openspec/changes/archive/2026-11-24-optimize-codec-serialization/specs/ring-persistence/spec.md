# Spec Delta

## ADDED Requirements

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

## MODIFIED Requirements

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
