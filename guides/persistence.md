# Persistence

Learn how to encode rings to binaries, save and load them from disk, share them through ETS, and make `RingServer` restart-safe. All persistence is opt-in and leaves the immutable value model unchanged.

## Codec

`ExRingRing.Persistence.Codec` wraps `term_to_binary` in a versioned envelope. The v2 format stores only the implementation, configuration, and nodes; the derived ring state is rebuilt on decode. Version 1 files containing the full ring are still readable. Decoding uses `:safe` mode, so untrusted binaries cannot create new atoms.

```elixir
ring = ExRingRing.make_from_keys([:a, :b, :c])
binary = ExRingRing.Persistence.Codec.encode(ring)

{:ok, loaded} = ExRingRing.Persistence.Codec.decode(binary)
loaded == ring
# => true
```

The compact payload needs no compression by default. Pass `compress: true` for smaller binaries at the cost of CPU:

```elixir
ring = ExRingRing.make_from_keys([:a, :b, :c])
compact = ExRingRing.Persistence.Codec.encode(ring)
compressed = ExRingRing.Persistence.Codec.encode(ring, compress: true)

byte_size(compressed) < byte_size(compact)
ExRingRing.Persistence.Codec.decode!(compressed) == ring
```

Malformed input returns an error rather than raising:

```elixir
ExRingRing.Persistence.Codec.decode(<<"garbage">>)
# => {:error, :decode_failed}
```

Use `decode!/1` when a failure should raise:

```elixir
ring = ExRingRing.make_from_keys([:a, :b, :c])
binary = ExRingRing.Persistence.Codec.encode(ring)
ring = ExRingRing.Persistence.Codec.decode!(binary)
```

## File Store

`ExRingRing.Persistence.File` writes atomically (temp file plus rename) and creates parent directories as needed.

```elixir
ring = ExRingRing.make_from_keys([:a, :b, :c])
path = Path.join(System.tmp_dir!(), "my_ring.er")

:ok = ExRingRing.Persistence.File.save(ring, path)
{:ok, loaded} = ExRingRing.Persistence.File.load(path)
loaded == ring
# => true
```

Bang variants raise instead of returning error tuples:

```elixir
ring = ExRingRing.make_from_keys([:a, :b, :c])
path = Path.join(System.tmp_dir!(), "ring_bang.er")

ExRingRing.Persistence.File.save!(ring, path)
loaded = ExRingRing.Persistence.File.load!(path)
```

A missing file returns an error; `load!/2` raises instead.

<!-- noverify -->
```elixir
ExRingRing.Persistence.File.load("/no/such/ring.er")
# => {:error, {:file_read, :enoent, "/no/such/ring.er"}}
```

The `ExRingRing.Persistence` facade re-exports these helpers:

```elixir
ring = ExRingRing.make_from_keys([:a, :b, :c])
binary = ExRingRing.Persistence.encode(ring)
ring = ExRingRing.Persistence.decode!(binary)
```

## ETS Store

`ExRingRing.Persistence.EtsStore` owns a public ETS table. Reads by table name go straight to ETS; mutations are serialized by the GenServer.

```elixir
ring = ExRingRing.make_from_keys([:a, :b])
{:ok, store} = ExRingRing.Persistence.EtsStore.start_link(ring: ring)
table = ExRingRing.Persistence.EtsStore.table(store)

{:ok, ^ring} = ExRingRing.Persistence.EtsStore.get_ring(table)
{:ok, 2} = ExRingRing.Persistence.EtsStore.get_node_count(table)
```

Mutations update the table so every reader sees the new ring:

```elixir
ring = ExRingRing.make_from_keys([:a, :b])
{:ok, store} = ExRingRing.Persistence.EtsStore.start_link(ring: ring)
table = ExRingRing.Persistence.EtsStore.table(store)

new_ring = ExRingRing.Persistence.EtsStore.add_node(store, ExRingRing.Domain.Entities.Node.make(:c))
ExRingRing.Persistence.EtsStore.get_ring(table)
# => {:ok, ^new_ring}
```

The table is deleted when its owner exits, after which readers get `{:error, :no_table}`.

## Durable RingServer

Pass `:persist_path` to load an existing ring on startup and save after every mutation (including health-check removals).

<!-- noverify -->
```elixir
path = Path.join(System.tmp_dir!(), "ring_server.er")
ring = ExRingRing.make_from_keys([:a, :b])

{:ok, server} =
  ExRingRing.RingServer.start_link(ring,
    persist_path: path,
    persist_async: false
  )

ring = ExRingRing.RingServer.add_node(server, ExRingRing.Domain.Entities.Node.make(:c))
# the updated ring is now stored at `path`
```

`:persist_async` moves writes to a background task for lower mutation latency; the default synchronous mode guarantees the file is current when a mutation returns.

Explicit save and load are available too:

<!-- noverify -->
```elixir
:ok = ExRingRing.RingServer.save(server)
{:ok, ring} = ExRingRing.RingServer.load(server, path)
```

## Next Steps

- [Configuration](configuration.md) — hash algorithms, virtual nodes, weights
- [Getting Started](getting_started.md) — ring basics
- [Architecture](architecture.md) — where persistence fits in the layer design
