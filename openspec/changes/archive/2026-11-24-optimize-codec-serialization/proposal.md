# Proposal

## Why

Running `mix bench` showed the dominant persistence cost is compression of the entire ring's vnode state: `codec.encode` takes ~32 ms and produces a ~282 KB binary for a 100-node ring, while raw serialization takes ~7 ms and `codec.decode` ~15 ms. Files and durable RingServer writes inherit this cost. Persisting only the source data (nodes + config) and rebuilding the ring on decode cuts the payload to ~10 KB and removes the need for default compression.

## What Changes

- **New v2 codec envelope**: serialize `{:ex_ring_ring, 2, impl_module, config, nodes}` instead of the full ring. Decode rebuilds the ring via `impl_module.make(nodes, config)`.
- **Backward compatibility**: continue decoding legacy v1 envelopes that store the full ring, so existing persisted files remain readable.
- **Configurable compression**: keep the `:compress` option; default to `false` for the compact v2 payload, with `true` available for users who want smaller binaries. v1 decode remains unchanged.
- **Validation**: validate decoded nodes/config before rebuilding; return error tuples instead of raising on malformed input.
- **Benchmarks**: add codec scenarios for v1-style full-state vs v2 compact encode/decode so the improvement is measurable.
- **Docs**: update the persistence guide to describe the compact format and compression trade-off.

**BREAKING**: none for readers — v1 files still decode. Newly written files use v2; tools that inspect the raw binary format must handle the new envelope.

## Capabilities

### New Capabilities
- (none)

### Modified Capabilities
- `ring-persistence`: codec format, backward-compatible decode, and compression option behavior change.

## Impact

- Affected code: `lib/ex_ring_ring/persistence/codec.ex`, persistence tests, `bench/persistence.exs`, `guides/persistence.md`.
- APIs: `Codec.encode/2` gains a meaningful default change for `:compress`; signatures unchanged.
- Dependencies: none.
- Systems: on-disk format version 2; existing v1 files remain readable.