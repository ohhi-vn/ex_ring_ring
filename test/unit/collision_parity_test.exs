defmodule ExRingRing.CollisionParityTest do
  use ExUnit.Case, async: true

  alias ExRingRing.Domain.Entities.Node
  alias ExRingRing.Infrastructure.HashAlgorithms

  # Reference model: rebuilds ring ownership naively from its definition.
  # A vnode's hash depends only on {sequence, key}; the owner of an item is the
  # node of the first vnode (ordered by {hash, sequence}) whose hash is >= the
  # item hash, wrapping to the head when every hash is lower.
  defp reference_owner(node_defs, base_count, byte_size, algo, item) do
    mask = :erlang.bsl(1, byte_size * 8) - 1
    item_hash = :erlang.band(HashAlgorithms.hash(algo, item), mask)

    sorted =
      for {key, weight} <- node_defs,
          weight > 0,
          count = max(1, round(base_count * weight)),
          seq <- 0..(count - 1) do
        {:erlang.band(HashAlgorithms.hash(algo, {seq, key}), mask), seq, key}
      end
      |> Enum.sort()

    case sorted do
      [] ->
        :error

      [first | _] ->
        {_, _, key} = Enum.find(sorted, first, fn {hash, _, _} -> hash >= item_hash end)
        key
    end
  end

  describe "implementations match the reference model" do
    test "collision-heavy ring (crc32, 1-byte mask)" do
      defs = [a: 1, b: 1, c: 2, d: 1]
      opts = [hash_algorithm: :crc32, max_hash_byte_size: 1]

      static = ExRingRing.make(to_nodes(defs), opts)
      dynamic = ExRingRing.make(to_nodes(defs), opts)

      for i <- 1..500 do
        item = "collide_#{i}"
        expected = reference_owner(defs, 256, 1, :crc32, item)
        {:ok, s} = ExRingRing.find_node(static, item)
        {:ok, d} = ExRingRing.find_node(dynamic, item)
        assert s.key == expected
        assert d.key == expected
      end
    end

    test "weighted and phantom mix across every algorithm" do
      defs = [{:a, 1}, {:b, 3}, {:c, 0}, {:d, 0.5}, {:tiny, 0.0001}]

      for algo <- [:md5, :sha, :sha256, :crc32, :phash2] do
        nodes = to_nodes(defs)
        opts = [hash_algorithm: algo, virtual_node_count: 32]

        static = ExRingRing.make(nodes, opts)
        dynamic = ExRingRing.make(nodes, opts)

        items = for i <- 1..150, do: "algo_#{algo}_#{i}"

        owners =
          for item <- items do
            expected = reference_owner(defs, 32, 4, algo, item)
            {:ok, s} = ExRingRing.find_node(static, item)
            {:ok, d} = ExRingRing.find_node(dynamic, item)
            assert s.key == d.key
            assert d.key == expected
            expected
          end

        reachable = for {key, weight} <- defs, weight > 0, do: key

        # Every observed owner must be reachable; well-weighted nodes must all
        # appear. A 1-vnode node (:tiny) may legitimately win nothing in a
        # finite sample.
        assert Enum.all?(owners, &(&1 in reachable))
        assert [:a, :b, :d] |> Enum.all?(&(&1 in owners))
      end
    end

    test "collect_nodes primary matches reference owner on collision-heavy ring" do
      defs = [a: 1, b: 1, c: 1, d: 1]
      opts = [hash_algorithm: :crc32, max_hash_byte_size: 1, virtual_node_count: 16]

      ring = ExRingRing.make(to_nodes(defs), opts)

      for i <- 1..200 do
        item = "replica_#{i}"
        collected = ExRingRing.collect_nodes(ring, item, 4)

        assert length(collected) == 4
        assert Enum.uniq(collected) == collected

        {:ok, owner} = ExRingRing.find_node(ring, item)
        assert hd(collected).key == owner.key
        assert owner.key == reference_owner(defs, 16, 1, :crc32, item)
      end
    end
  end

  test "ownership survives membership churn identically in both implementations" do
    opts = [hash_algorithm: :crc32, max_hash_byte_size: 1, virtual_node_count: 32]

    initial =
      {ExRingRing.make(to_nodes(a: 1, b: 1), opts), ExRingRing.make(to_nodes(a: 1, b: 1), opts)}

    steps = [
      {:add, Node.make(:c, :c)},
      {:add, Node.make(:c, :c, 5)},
      {:add, Node.make(:d, :d, 0.25)},
      {:remove, :b},
      {:add, Node.make(:e, :e, 0)},
      {:remove, :a},
      {:add, Node.make(:a, :a, 2)}
    ]

    items = for i <- 1..120, do: "churn_#{i}"

    {_static, dynamic} =
      Enum.reduce(steps, initial, fn step, {static, dynamic} ->
        {static, dynamic} =
          case step do
            {:add, node} ->
              {ExRingRing.add_node(static, node), ExRingRing.add_node(dynamic, node)}

            {:remove, key} ->
              {ExRingRing.remove_node(static, key), ExRingRing.remove_node(dynamic, key)}
          end

        verify_ownership(static, dynamic, items, step)
        {static, dynamic}
      end)

    assert ExRingRing.get_node_count(dynamic) == 4
  end

  defp verify_ownership(static, dynamic, items, step) do
    for item <- items do
      {:ok, s} = ExRingRing.find_node(static, item)
      {:ok, d} = ExRingRing.find_node(dynamic, item)
      assert s.key == d.key, "divergence after #{inspect(step)} for #{item}"
    end
  end

  defp to_nodes(defs) do
    Enum.map(defs, fn {key, weight} -> Node.make(key, key, weight) end)
  end
end
