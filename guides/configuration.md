# Configuration

Reference for ring options, hash algorithms, weights, phantom nodes, telemetry, and persistence.

## Options

All options are optional and passed to `make/2` or `make_from_keys/2`:

```elixir
nodes = ExRingRing.list_to_nodes([:a, :b, :c])

ring =
  ExRingRing.make(nodes,
    virtual_node_count: 512,
    max_hash_byte_size: 8,
    hash_algorithm: :sha256,
    implementation: :dynamic
  )
```

| Option | Type | Default | Description |
|--------|------|---------|-------------|
| `:virtual_node_count` | `pos_integer` | `256` | Virtual nodes per physical node |
| `:max_hash_byte_size` | `pos_integer` | `4` | Significant hash bytes used |
| `:hash_algorithm` | `atom` | `:md5` | Hash function |
| `:implementation` | `:static \| :dynamic` | `:static` | Ring data structure |

## Hash Algorithms

| Algorithm | Byte Size | Use Case |
|-----------|-----------|----------|
| `:md5` | 16 | General purpose (default) |
| `:sha` | 20 | Larger hash space |
| `:sha256` | 32 | Maximum hash quality |
| `:crc32` | 4 | High throughput |
| `:phash2` | 4 | Erlang native, no binary conversion |

`max_hash_byte_size` is clamped to the algorithm's byte size:

```elixir
ring = ExRingRing.make_from_keys([:a], hash_algorithm: :sha256, max_hash_byte_size: 32)
ring = ExRingRing.make_from_keys([:a], hash_algorithm: :crc32)
```

## Virtual Nodes

More virtual nodes improve distribution at the cost of memory:

```elixir
low = ExRingRing.make_from_keys([:a, :b], virtual_node_count: 128)
high = ExRingRing.make_from_keys([:a, :b], virtual_node_count: 1024)

ExRingRing.get_node_count(low) == ExRingRing.get_node_count(high)
# => true (physical node count is unchanged)
```

## Node Weights

Weights scale a node's virtual node count. Positive weights always get at least one virtual node, even fractions:

```elixir
weighted =
  ExRingRing.list_to_nodes([
    {:server_a, "10gb_ram", [weight: 2]},
    {:server_b, "10gb_ram", [weight: 2]},
    {:server_c, "4gb_ram", [weight: 1]}
  ])

small = ExRingRing.Domain.Entities.Node.make(:tiny, "data", weight: 0.0001)
ring = ExRingRing.make([small])
ExRingRing.find_node(ring, "key")
# => {:ok, %ExRingRing.Domain.Entities.Node{key: :tiny}}
```

### Phantom Nodes

Weight `0` marks a standby node: counted, but never returned by lookups.

```elixir
nodes = [
  ExRingRing.Domain.Entities.Node.make(:active, "primary", weight: 1),
  ExRingRing.Domain.Entities.Node.make(:standby, "failover", weight: 0)
]

ring = ExRingRing.make(nodes)

ExRingRing.get_node_count(ring) # => 2
ExRingRing.find_node(ring, "key") # never returns :standby
```

Promote a phantom by re-adding it with a positive weight:

```elixir
ring =
  ExRingRing.add_node(
    ring,
    ExRingRing.Domain.Entities.Node.make(:standby, "now_active", weight: 1)
  )
```

## Error Behavior

| Situation | Result |
|-----------|--------|
| Unknown `:hash_algorithm` / `:implementation` | raises `ArgumentError` |
| Non-positive counts | raises `ArgumentError` |
| Negative node weight | raises `ArgumentError` |
| Non-`%Node{}` term passed to `make/2` | raises `ArgumentError` |
| `find_node/2` on empty or all-phantom ring | returns `:error` |
| `collect_nodes/3` on empty or all-phantom ring | returns `[]` |
| `remove_node/2` for absent key | no-op |

## Telemetry

Events are emitted when the optional `:telemetry` dependency is available:

- `[:ex_ring_ring, :make]`, `[:ex_ring_ring, :add_nodes]`, `[:ex_ring_ring, :remove_nodes]` — measurement `node_count`
- `[:ex_ring_ring, :find_node]`, `[:ex_ring_ring, :collect_nodes]` — measurement `duration`

Metadata includes `:implementation` and `:algorithm`:

```elixir
:telemetry.attach(
  "my-handler",
  [:ex_ring_ring, :find_node],
  fn event, measurements, metadata, _config ->
    IO.inspect({event, measurements, metadata})
  end,
  nil
)
```

## Persistence

Persistence is opt-in. See [Persistence](persistence.md) for the full guide; the shortest durable setup is:

<!-- noverify -->
```elixir
path = Path.join(System.tmp_dir!(), "my_ring.er")
ring = ExRingRing.make_from_keys([:a, :b, :c])
:ok = ExRingRing.Persistence.File.save(ring, path)
{:ok, ring} = ExRingRing.Persistence.File.load(path)
```

## Next Steps

- [Getting Started](getting_started.md) — ring basics
- [Implementation Strategies](implementation_strategies.md) — choose static or dynamic
- [Persistence](persistence.md) — codec, file and ETS stores
