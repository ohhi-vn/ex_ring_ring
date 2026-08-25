defmodule ExRingRing.Application.Services.HashRingServiceTest do
  use ExUnit.Case, async: true

  alias ExRingRing.Domain.Entities.Node
  alias ExRingRing.Infrastructure.HashRing.{Dynamic, Static}

  @impls [:static, :dynamic]

  for impl <- @impls do
    describe "implementation: #{inspect(impl)}" do
      test "create_ring/2 builds a ring with nodes" do
        ring = ExRingRing.make_from_keys([:a, :b, :c], implementation: unquote(impl))
        assert length(ExRingRing.get_nodes(ring)) == 3
        assert ExRingRing.get_node_count(ring) == 3
        refute ExRingRing.empty?(ring)
      end

      test "empty ring reports zero count and empty?/1" do
        ring = ExRingRing.make([], implementation: unquote(impl))
        assert ExRingRing.get_node_count(ring) == 0
        assert ExRingRing.get_nodes(ring) == []
        assert ExRingRing.empty?(ring)
      end

      test "add_node/2 and add_nodes/2" do
        ring = ExRingRing.make([], implementation: unquote(impl))
        ring = ExRingRing.add_node(ring, Node.make(:a))
        ring = ExRingRing.add_nodes(ring, [Node.make(:b), Node.make(:c)])
        assert ExRingRing.get_node_count(ring) == 3
      end

      test "adding node with existing key replaces it" do
        keys = [implementation: unquote(impl)]
        ring = ExRingRing.make_from_keys([:a], keys)
        ring = ExRingRing.add_node(ring, Node.make(:a, "new", 5))

        [node] = ExRingRing.get_nodes(ring)
        assert node.data == "new"
        assert node.weight == 5
      end

      test "remove_node/2 ignores absent keys" do
        keys = [implementation: unquote(impl)]
        ring = ExRingRing.make_from_keys([:a, :b], keys)
        updated = ExRingRing.remove_node(ring, :missing)
        assert ExRingRing.get_node_count(updated) == 2
        assert updated.impl_state == ring.impl_state
      end

      test "remove_nodes/2 removes several keys" do
        keys = [implementation: unquote(impl)]
        ring = ExRingRing.make_from_keys([:a, :b, :c, :d], keys)
        ring = ExRingRing.remove_nodes(ring, [:a, :d])
        assert Enum.map(ExRingRing.get_nodes(ring), & &1.key) |> Enum.sort() == [:b, :c]
      end

      test "find_node/2 returns {:ok, node} or :error for empty ring" do
        keys = [implementation: unquote(impl)]
        ring = ExRingRing.make_from_keys([:a, :b, :c], keys)
        assert {:ok, %Node{}} = ExRingRing.find_node(ring, "item")

        empty = ExRingRing.make([], implementation: unquote(impl))
        assert ExRingRing.find_node(empty, "item") == :error
      end

      test "find_node/2 is deterministic" do
        keys = [implementation: unquote(impl)]
        ring = ExRingRing.make_from_keys([:a, :b, :c, :d], keys)
        {:ok, n1} = ExRingRing.find_node(ring, "item_1")
        {:ok, n2} = ExRingRing.find_node(ring, "item_1")
        assert n1 == n2
      end

      test "collect_nodes/3 returns distinct nodes in priority order" do
        keys = [implementation: unquote(impl)]
        ring = ExRingRing.make_from_keys([:a, :b, :c, :d, :e], keys)

        one = ExRingRing.collect_nodes(ring, "item", 1)
        three = ExRingRing.collect_nodes(ring, "item", 3)
        all = ExRingRing.collect_nodes(ring, "item", 10)

        assert length(one) == 1
        assert length(three) == 3
        assert Enum.uniq(three) == three
        assert Enum.take(three, 1) == one
        assert length(all) == 5
        assert Enum.uniq(all) == all
      end

      test "collect_nodes/3 with zero count returns empty list" do
        keys = [implementation: unquote(impl)]
        ring = ExRingRing.make_from_keys([:a, :b], keys)
        assert ExRingRing.collect_nodes(ring, "item", 0) == []
      end

      test "collect_nodes/3 on empty ring returns empty list" do
        ring = ExRingRing.make([], implementation: unquote(impl))
        assert ExRingRing.collect_nodes(ring, "item", 3) == []
      end

      test "hash/2 via implementation exposes stable item hash" do
        keys = [implementation: unquote(impl)]
        ring = ExRingRing.make_from_keys([:a], keys)
        impl_mod = if unquote(impl) == :static, do: Static, else: Dynamic

        h1 = impl_mod.hash("item", ring.impl_state)
        h2 = impl_mod.hash("item", ring.impl_state)
        assert is_integer(h1) and h1 >= 0 and h1 == h2
      end

      test "phantom nodes are invisible to find/collect but counted" do
        nodes = [
          Node.make(:active, :active, weight: 1),
          Node.make(:standby, :standby, weight: 0)
        ]

        ring = ExRingRing.make(nodes, implementation: unquote(impl))

        assert ExRingRing.get_node_count(ring) == 2

        owners =
          for i <- 1..50 do
            {:ok, node} = ExRingRing.find_node(ring, "item_#{i}")
            node.key
          end

        assert Enum.uniq(owners) == [:active]

        collected = ExRingRing.collect_nodes(ring, "item_1", 5)
        refute Enum.any?(collected, &(&1.key == :standby))

        assert ExRingRing.collect_nodes(ring, "item_1", 5) |> length() == 1
      end

      test "promoting a phantom makes it reachable" do
        nodes = [Node.make(:active, :active, 1), Node.make(:standby, :standby, 0)]
        ring = ExRingRing.make(nodes, implementation: unquote(impl))
        ring = ExRingRing.add_node(ring, Node.make(:standby, :standby, 1))

        keys = for i <- 1..200, do: "promote_#{i}"

        reached =
          keys
          |> Enum.map(fn key ->
            {:ok, node} = ExRingRing.find_node(ring, key)
            node.key
          end)
          |> Enum.uniq()
          |> Enum.sort()

        assert reached == [:active, :standby]
      end

      test "re-adding a node with lower weight shrinks its vnodes correctly" do
        keys = [implementation: unquote(impl), virtual_node_count: 64]
        ring = ExRingRing.make_from_keys([:big, :small], virtual_node_count: 64)
        ring = ExRingRing.add_node(ring, Node.make(:big, :big, 8))
        ring = ExRingRing.add_node(ring, Node.make(:big, :big, 1))

        fresh = ExRingRing.make_from_keys([:big, :small], keys)

        for i <- 1..100 do
          item = "shrink_#{i}"
          {:ok, a} = ExRingRing.find_node(ring, item)
          {:ok, b} = ExRingRing.find_node(fresh, item)
          assert a.key == b.key
        end
      end
    end
  end

  test "both implementations produce identical ownership" do
    nodes = ExRingRing.list_to_nodes([:a, :b, :c, :d, :e])
    static = ExRingRing.make(nodes, implementation: :static)
    dynamic = ExRingRing.make(nodes, implementation: :dynamic)

    for i <- 1..300 do
      item = "parity_#{i}"
      {:ok, s} = ExRingRing.find_node(static, item)
      {:ok, d} = ExRingRing.find_node(dynamic, item)
      assert s.key == d.key
    end
  end
end
