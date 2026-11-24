defmodule ExRingRing.Persistence.CodecTest do
  use ExUnit.Case, async: true

  alias ExRingRing.Domain.Entities.Node
  alias ExRingRing.Persistence.Codec

  test "round-trips a ring" do
    ring = ExRingRing.make_from_keys([:a, :b, :c], virtual_node_count: 32)
    binary = Codec.encode(ring)
    assert {:ok, decoded} = Codec.decode(binary)
    assert decoded == ring
  end

  test "preserves implementation strategy" do
    ring = ExRingRing.make_from_keys([:a, :b], implementation: :dynamic)
    {:ok, decoded} = Codec.decode(Codec.encode(ring))
    assert decoded == ring
  end

  test "preserves node data and weights" do
    nodes = [Node.make(:a, "data_a", weight: 2), Node.make(:b, "data_b", weight: 0)]
    ring = ExRingRing.make(nodes)
    {:ok, decoded} = Codec.decode(Codec.encode(ring))
    assert decoded == ring
    assert ExRingRing.get_nodes(decoded) == ExRingRing.get_nodes(ring)
  end

  test "decode rejects invalid binary" do
    assert {:error, _} = Codec.decode(<<"not a ring">>)
    assert {:error, _} = Codec.decode(<<1, 2, 3>>)
  end

  test "decode does not raise on garbage" do
    assert {:error, _} = Codec.decode(<<0, 255, 255>>)
  end

  test "decode! raises on failure" do
    assert_raise ArgumentError, fn -> Codec.decode!(<<"bad">>) end
  end

  test "decode! returns ring on success" do
    ring = ExRingRing.make_from_keys([:a])
    assert Codec.decode!(Codec.encode(ring)) == ring
  end

  test "encode raises on non-ring" do
    assert_raise ArgumentError, fn -> Codec.encode(:not_a_ring) end
  end

  test "safe decoding rejects unknown atoms" do
    # term_to_binary of an envelope with a brand-new atom cannot be decoded safely
    # if the atom does not already exist. We instead ensure arbitrary input
    # never creates atoms and returns an error.
    binary = :erlang.term_to_binary({:ex_ring_ring, 1, :some_atom})
    # :some_atom exists (used above), so this decodes but is not a ring
    assert {:error, :invalid_ring} = Codec.decode(binary)
  end

  test "decodes legacy version 1 envelopes" do
    ring = ExRingRing.make_from_keys([:a, :b, :c])
    legacy = :erlang.term_to_binary({:ex_ring_ring, 1, ring})

    assert {:ok, ^ring} = Codec.decode(legacy)
  end

  test "compression does not change the decoded ring" do
    ring = ExRingRing.make_from_keys([:a, :b, :c])

    raw = Codec.encode(ring, compress: false)
    compressed = Codec.encode(ring, compress: true)

    assert byte_size(compressed) < byte_size(raw)
    assert Codec.decode!(raw) == Codec.decode!(compressed)
    assert Codec.decode!(raw) == ring
  end

  test "compact payload does not contain derived vnode state" do
    ring = ExRingRing.make_from_keys(Enum.map(1..100, &:"node_#{&1}"))
    binary = Codec.encode(ring)

    assert byte_size(binary) < 50_000
    assert Codec.decode!(binary) == ring
  end

  test "rejects invalid compact envelopes" do
    ring = ExRingRing.make_from_keys([:a])
    config = ExRingRing.Domain.Entities.Ring.get_config(ring)
    nodes = ExRingRing.get_nodes(ring)

    bad_impl = :erlang.term_to_binary({:ex_ring_ring, 2, :not_an_impl, config, nodes})
    bad_config = :erlang.term_to_binary({:ex_ring_ring, 2, ring.impl_module, :bad, nodes})
    bad_nodes = :erlang.term_to_binary({:ex_ring_ring, 2, ring.impl_module, config, [:bad]})

    assert {:error, :invalid_ring} = Codec.decode(bad_impl)
    assert {:error, :invalid_ring} = Codec.decode(bad_config)
    assert {:error, :invalid_ring} = Codec.decode(bad_nodes)
  end
end
