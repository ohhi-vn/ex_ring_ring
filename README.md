# ExRingRing

A consistent hash ring implementation in Elixir with Clean Architecture.

> ⚠️ **EXPERIMENTAL / UNDER ACTIVE DEVELOPMENT** ⚠️
>
> Early development — **not ready for production use**.

## Features

- Consistent hashing with virtual nodes for balanced key distribution
- Weighted nodes and zero-weight phantom (standby) nodes
- Hash algorithms: MD5, SHA, SHA256, CRC32, phash2
- Two strategies: `:static` (fast reads) and `:dynamic` (fast writes)
- Immutable rings — lock-free concurrent reads
- Optional supervised `RingServer` with health checks and durable persistence
- Optional BEAM cluster membership and telemetry events

## Installation

```elixir
def deps do
  [
    {:ex_ring_ring, "~> 0.1.0"}
  ]
end
```

## Quick Start

```elixir
ring = ExRingRing.make_from_keys([:cache_a, :cache_b, :cache_c])

{:ok, node} = ExRingRing.find_node(ring, "session_42")
node.key  # => the node owning this key (deterministic for a given ring)

[primary | replicas] = ExRingRing.collect_nodes(ring, "session_42", 3)
```

## Guides

1. [Getting Started](guides/getting_started.md) — create rings, find and replicate keys, change membership
2. [Configuration](guides/configuration.md) — options, algorithms, weights, phantoms, telemetry
3. [Implementation Strategies](guides/implementation_strategies.md) — static vs dynamic, parity
4. [Persistence](guides/persistence.md) — codec, file and ETS stores, durable `RingServer`

See [Architecture](guides/architecture.md) for the internal layer design.

## License

Apache License 2.0
