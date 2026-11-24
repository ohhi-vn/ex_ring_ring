# ring-error-contract Specification

## Purpose

Defines the validation and error contracts that all public entry points and internal helpers must honor, so callers can rely on consistent failure modes.

## Requirements

### Requirement: ArgumentError for invalid configuration
The system SHALL raise ArgumentError, naming the offending term, for unknown algorithms, unknown implementations, non-positive counts, and non-node terms.

#### Scenario: Unknown algorithm
- **WHEN** make is called with an unsupported hash_algorithm
- **THEN** it raises ArgumentError mentioning the algorithm

#### Scenario: Non-node term
- **WHEN** make or add_node receives a term that is not a Node struct
- **THEN** it raises ArgumentError identifying the term

### Requirement: HashAlgorithms lookup errors
HashAlgorithms.get_algorithm SHALL raise ArgumentError for unknown algorithms instead of KeyError.

#### Scenario: Unknown algorithm lookup
- **WHEN** get_algorithm is called with an unsupported atom
- **THEN** it raises ArgumentError

### Requirement: Ring term validation
Operations that require a ring SHALL fail fast with a clear error when given a non-ring term.

#### Scenario: Non-ring input
- **WHEN** find_node is called with a non-ring term
- **THEN** it raises a FunctionClauseError or ArgumentError

### Requirement: Node weight validation
Node.make SHALL reject negative weights and accept zero and positive weights including fractions.

#### Scenario: Negative weight
- **WHEN** Node.make is called with a negative weight
- **THEN** it raises ArgumentError

#### Scenario: Zero weight phantom
- **WHEN** Node.make is called with weight 0
- **THEN** a valid phantom node is created

### Requirement: Input shape validation
Functions accepting options SHALL validate that options is a list and counts are integers, raising ArgumentError otherwise.

#### Scenario: Non-list options
- **WHEN** make is called with a non-list options value
- **THEN** it raises ArgumentError

### Requirement: Lookups never raise on empty data
find_node and collect_nodes SHALL return :error and [] respectively for empty or all-phantom rings without raising.

#### Scenario: Empty ring find
- **WHEN** find_node is called on an empty ring
- **THEN** it returns :error

#### Scenario: Empty ring collect
- **WHEN** collect_nodes is called on an empty ring
- **THEN** it returns []
