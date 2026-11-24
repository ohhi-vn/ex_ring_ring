# Implementation Strategies

ExRingRing offers two ring implementations. They produce identical topologies and lookup results for the same nodes and configuration; only performance characteristics differ. Rings are immutable values, safe to read concurrently without locks.

## Decision Table

| | `:static` (default) | `:dynamic` |
|---|---|---|
| Structure | Sorted tuple (+ per-node vnode cache) | `:gb_trees` tree |
| Lookup | O(log V) binary search | O(log V) successor traversal |
| Add node | O(K hash + V log V sort) — only changed nodes are re-hashed | O(log V) insert |
| Remove node | O(V) filter | O(log V) delete |
| Memory | Higher (tuple + cached vnode lists) | Higher (tree nodes + pointers) |
| Choose when | Reads dominate | Writes dominate |

Both handle hash collisions identically: the first virtual node by hash, then sequence, wins.

## Static

Best for stable membership and read-heavy workloads — service discovery, configuration rings.

```elixir
ring = ExRingRing.make_from_keys([:a, :b, :c], implementation: :static)
```

- `make/2` sorts all virtual nodes into a tuple — O(V log V)
- `add_nodes/2` hashes only the changed nodes, reuses cached vnode lists for the rest, then re-sorts the tuple — O(K hash + V log V)
- `remove_nodes/2` filters the tuple — O(V)
- `find_node/2` uses lower-bound binary search — O(log V)

The per-node vnode cache duplicates the vnode structs held in the tuple, so static uses more memory than a bare tuple; in exchange, repeated membership changes avoid re-hashing unchanged nodes.

### Measured performance (1–5 nodes, default 256 vnodes/node)

| Operation (5 nodes) | Static | Dynamic |
|---|---:|---:|
| `find_node/2` | ~0.65 µs | ~0.85 µs |
| `collect_nodes/3` | ~0.80 µs | ~1.20 µs |
| `add_node/2` | ~359 µs | ~147 µs |

Static is consistently faster for reads. Writes are cheaper than before (the 5-node `add_node/2` cost fell from ~876 µs to ~359 µs after caching), but dynamic still wins on pure update throughput because it inserts only affected vnodes instead of re-sorting the tuple. Run `mix bench.scale` to reproduce on your hardware.

For a more realistic comparison, `mix bench.mixed` runs a deterministic 60% read / 40% write workload over 100,000 distinct item keys, and `mix bench.sync` measures add/remove latency with and without file persistence. See [Benchmarks](../bench/README.md) for details.

## Dynamic

Best for frequently changing membership — ephemeral nodes, auto-scaling pools.

```elixir
ring = ExRingRing.make_from_keys([:a, :b, :c], implementation: :dynamic)
```

- `make/2` inserts virtual nodes into the tree — O(V log V)
- `add_node/2` inserts only new virtual nodes — O(log V)
- `remove_node/2` removes only affected virtual nodes — O(log V)

## Verifying Parity

The same operations on both implementations yield the same owners:

```elixir
nodes = ExRingRing.list_to_nodes([:a, :b, :c, :d, :e])

static_ring = ExRingRing.make(nodes, implementation: :static)
dynamic_ring = ExRingRing.make(nodes, implementation: :dynamic)

[static_ring, dynamic_ring]
|> Enum.map(fn ring ->
  Enum.map(1..100, &"item_#{&1}")
  |> Enum.map(fn item -> {:ok, node} = ExRingRing.find_node(ring, item); node.key end)
end)
|> then(fn [static_keys, dynamic_keys] -> static_keys == dynamic_keys end)
# => true
```

## Next Steps

- [Configuration](configuration.md) — virtual node count and other options
- [Getting Started](getting_started.md) — ring basics
- [Architecture](architecture.md) — how implementations plug into the domain layer
