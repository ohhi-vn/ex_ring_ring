# Tasks

## 1. Error contract standardization

- [x] 1.1 Make HashAlgorithms.get_algorithm/1 raise ArgumentError for unknown algorithms and verify hash_algorithms_test.exs expectations updated
- [x] 1.2 Add validation guards for non-list opts and non-integer counts in HashConfig.new and CreateRing.call and verify error_handling tests pass
- [x] 1.3 Standardize Node.make/3 opts handling and validate weight types and verify node tests pass
- [x] 1.4 Ensure ring operations on non-ring terms raise clear errors and verify error_handling test passes

## 2. Dynamic implementation correctness

- [x] 2.1 Fix update_vnodes weight-shrink path to delete correct seq range and verify shrink test passes
- [x] 2.2 Fix remove_virtual_nodes recursion termination and base-state consistency and verify remove tests pass
- [x] 2.3 Verify phantom promotion and demotion across both implementations and add parity test

## 3. Performance improvements

- [x] 3.1 Add fast paths for empty and single-node rings in find_node and collect_nodes and verify benchmarks/tests
- [x] 3.2 Optimize vnode build and sort in Static implementation and verify collision parity tests pass
- [x] 3.3 Reduce allocations in hash paths where safe and verify hash algorithm tests pass

## 4. Telemetry integration

- [x] 4.1 Add optional :telemetry dependency and Code.ensure_loaded? guards and verify compilation without telemetry
- [x] 4.2 Emit telemetry events from HashRingService for make/add/remove/find/collect and verify events captured in tests
- [x] 4.3 Document telemetry events in guides and verify guide renders

## 5. Supervised RingServer

- [x] 5.1 Implement ExRingRing.RingServer GenServer with init/find/collect/add/remove and verify unit tests
- [x] 5.2 Add health-check loop and auto-removal with callback and verify health tests
- [x] 5.3 Add Supervisor child spec and restart strategy and verify supervisor test

## 6. Cluster membership

- [x] 6.1 Implement node join/leave detection via :pg and net_kernel and verify single-node mode works
- [x] 6.2 Broadcast membership changes and reconcile on reconnect and verify cluster tests
- [x] 6.3 Add partition-aware reconciliation and dedup and verify partition test

## 7. Integration and docs

- [x] 7.1 Run full test suite and dialyzer and verify no regressions
- [x] 7.2 Update README and guides for new APIs and verify examples compile
