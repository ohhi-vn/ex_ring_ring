# Getting Started

This tutorial takes you from a list of keys to a working consistent hash ring: create nodes, find and replicate keys, change membership, and handle errors.

## 1. Install

```elixir
def deps do
  [
    {:ex_ring_ring, "~> 0.1.0"}
  ]
end
```

Then run `mix deps.get`.

## 2. Create Nodes

Nodes are ring members. Use `list_to_nodes/1` for keys, key/data pairs, or weighted nodes:

```elixir
nodes = ExRingRing.list_to_nodes([:a, :b, :c])

weighted_nodes =
  ExRingRing.list_to_nodes([
    {:node1, "192.168.1.1", [weight: 2]},
    {:node2, "192.168.1.2", [weight: 1]}
  ])
```

## 3. Create a Ring

Build from nodes, or directly from keys:

```elixir
ring = ExRingRing.make(nodes)
ring = ExRingRing.make_from_keys([:a, :b, :c, :d, :e])
```

Rings are immutable values. Every mutation returns a new ring; existing rings remain valid and can be shared across processes.

## 4. Find the Owner of a Key

```elixir
{:ok, node} = ExRingRing.find_node(ring, "user_42")
node.key
```

An empty (or all-phantom) ring returns `:error` instead of raising:

```elixir
ExRingRing.find_node(ExRingRing.make([]), "anything")
# => :error
```

## 5. Collect Replicas

Collect distinct nodes in priority order — the first is primary, the rest are replicas:

```elixir
[primary | replicas] = ExRingRing.collect_nodes(ring, "user_42", 3)
```

The count is capped at the number of reachable nodes.

## 6. Change Membership

```elixir
ring = ExRingRing.add_node(ring, ExRingRing.Domain.Entities.Node.make(:f))
ring = ExRingRing.add_nodes(ring, ExRingRing.list_to_nodes([:g, :h]))
ring = ExRingRing.remove_node(ring, :a)
ring = ExRingRing.remove_nodes(ring, [:b, :c])
```

Consistent hashing means only about `1/N` of keys remap when membership changes, where N is the number of nodes.

## 7. Inspect the Ring

```elixir
ExRingRing.is_ring(ring)          # => true
ExRingRing.get_node_count(ring)   # number of nodes, including phantoms
ExRingRing.empty?(ring)           # => false
length(ExRingRing.get_nodes(ring))
```

## 8. Handle Errors

Invalid configuration fails fast with `ArgumentError`:

```elixir
try do
  ExRingRing.make_from_keys([:a], hash_algorithm: :sha512)
rescue
  error in ArgumentError -> error
end
```

Lookups on empty data never raise. See [Configuration](configuration.md) for the full error table.

## Complete Example

A small distributed cache simulation:

```elixir
nodes = ExRingRing.list_to_nodes([:cache_1, :cache_2, :cache_3, :cache_4, :cache_5])
ring = ExRingRing.make(nodes)

"session_42"
|> then(fn key -> ExRingRing.find_node(ring, key) end)
|> then(fn {:ok, node} -> node.key end)

# Simulate a failure; most keys keep the same owner
ring = ExRingRing.remove_node(ring, :cache_3)
ExRingRing.get_node_count(ring)
```

## Next Steps

- [Configuration](configuration.md) — algorithms, weights, phantom nodes, telemetry
- [Implementation Strategies](implementation_strategies.md) — static vs dynamic
- [Persistence](persistence.md) — save and restore rings
- [Architecture](architecture.md) — internal design
