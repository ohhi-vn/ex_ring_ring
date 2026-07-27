defmodule ExRingRingTest do
  use ExUnit.Case
  doctest ExRingRing

  alias ExRingRing.Domain.Entities.Node
  alias ExRingRing.Domain.Entities.Ring

  @moduletag :integration

  describe "Node" do
    test "creates node with key only" do
      node = Node.make(:test)
      assert node.key == :test
      assert node.data == :test
      assert node.weight == 1
    end

    test "creates node with key and data" do
      node = Node.make(:test, "data")
      assert node.key == :test
      assert node.data == "data"
      assert node.weight == 1
    end

    test "creates node with weight" do
      node = Node.make(:test, "data", 5)
      assert node.weight == 5
    end

    test "creates node with options" do
      node = Node.make(:test, "data", weight: 3)
      assert node.weight == 3
    end

    test "rejects negative weight" do
      assert_raise ArgumentError, "weight must be >= 0, got: -1", fn ->
        Node.make(:test, "data", -1)
      end
    end

    test "is_node check" do
      assert Node.is_node(Node.make(:test))
      refute Node.is_node(:not_a_node)
    end
  end

  describe "Ring creation" do
    test "creates empty ring" do
      ring = ExRingRing.make([])
      assert Ring.is_ring(ring)
      assert ExRingRing.get_node_count(ring) == 0
      assert ExRingRing.get_nodes(ring) == []
    end

    test "creates ring with nodes" do
      nodes = ExRingRing.list_to_nodes([:a, :b, :c])
      ring = ExRingRing.make(nodes)
      assert Ring.is_ring(ring)
      assert ExRingRing.get_node_count(ring) == 3
    end

    test "creates ring from keys" do
      ring = ExRingRing.make_from_keys([:a, :b, :c])
      assert ExRingRing.get_node_count(ring) == 3
    end

    test "creates ring with custom options" do
      ring = ExRingRing.make_from_keys([:a, :b], virtual_node_count: 128, hash_algorithm: :sha256)
      assert ExRingRing.get_node_count(ring) == 2
    end

    test "creates ring with dynamic implementation" do
      ring = ExRingRing.make_from_keys([:a, :b], implementation: :dynamic)
      assert ExRingRing.get_node_count(ring) == 2
    end
  end

  describe "Adding nodes" do
    test "adds node to empty ring" do
      ring = ExRingRing.make([])
      ring = ExRingRing.add_node(ring, Node.make(:a))
      assert ExRingRing.get_node_count(ring) == 1
    end

    test "adds multiple nodes" do
      ring = ExRingRing.make([])
      ring = ExRingRing.add_nodes(ring, ExRingRing.list_to_nodes([:a, :b, :c]))
      assert ExRingRing.get_node_count(ring) == 3
    end

    test "overwrites existing node with same key" do
      ring = ExRingRing.make_from_keys([:a])
      ring = ExRingRing.add_node(ring, Node.make(:a, "new_data", 5))
      assert ExRingRing.get_node_count(ring) == 1
      nodes = ExRingRing.get_nodes(ring)
      assert Enum.find(nodes, fn n -> n.key == :a end).data == "new_data"
      assert Enum.find(nodes, fn n -> n.key == :a end).weight == 5
    end
  end

  describe "Removing nodes" do
    test "removes node from ring" do
      ring = ExRingRing.make_from_keys([:a, :b, :c])
      ring = ExRingRing.remove_node(ring, :b)
      assert ExRingRing.get_node_count(ring) == 2
      refute Enum.any?(ExRingRing.get_nodes(ring), fn n -> n.key == :b end)
    end

    test "removes multiple nodes" do
      ring = ExRingRing.make_from_keys([:a, :b, :c, :d])
      ring = ExRingRing.remove_nodes(ring, [:a, :c])
      assert ExRingRing.get_node_count(ring) == 2
    end

    test "removing non-existent node is no-op" do
      ring = ExRingRing.make_from_keys([:a])
      ring = ExRingRing.remove_node(ring, :nonexistent)
      assert ExRingRing.get_node_count(ring) == 1
    end
  end

  describe "Finding nodes" do
    test "finds node for item in non-empty ring" do
      ring = ExRingRing.make_from_keys([:a, :b, :c, :d, :e])
      {:ok, node} = ExRingRing.find_node(ring, "test_item")
      assert node.key in [:a, :b, :c, :d, :e]
    end

    test "returns error for empty ring" do
      ring = ExRingRing.make([])
      assert ExRingRing.find_node(ring, "test") == :error
    end

    test "consistent hashing - same item always maps to same node" do
      ring = ExRingRing.make_from_keys([:a, :b, :c, :d, :e])
      {:ok, node1} = ExRingRing.find_node(ring, "consistent_item")
      {:ok, node2} = ExRingRing.find_node(ring, "consistent_item")
      assert node1.key == node2.key
    end
  end

  describe "Collecting nodes" do
    test "collects multiple nodes for replication" do
      ring = ExRingRing.make_from_keys([:a, :b, :c, :d, :e])
      nodes = ExRingRing.collect_nodes(ring, "item", 3)
      assert length(nodes) == 3
      assert Enum.uniq(nodes) == nodes
    end

    test "collects all nodes when count exceeds ring size" do
      ring = ExRingRing.make_from_keys([:a, :b, :c])
      nodes = ExRingRing.collect_nodes(ring, "item", 10)
      assert length(nodes) == 3
    end

    test "collects zero nodes" do
      ring = ExRingRing.make_from_keys([:a, :b, :c])
      nodes = ExRingRing.collect_nodes(ring, "item", 0)
      assert nodes == []
    end

    test "collects nodes in priority order" do
      ring = ExRingRing.make_from_keys([:a, :b, :c, :d, :e])
      nodes1 = ExRingRing.collect_nodes(ring, "item", 1)
      nodes2 = ExRingRing.collect_nodes(ring, "item", 2)
      nodes3 = ExRingRing.collect_nodes(ring, "item", 3)

      assert List.first(nodes1) == List.first(nodes2)
      assert List.first(nodes2) == List.first(nodes3)
      assert Enum.take(nodes2, 2) == nodes1 ++ [List.last(nodes2)]
    end
  end

  describe "Consistent hashing properties" do
    test "minimal disruption when adding node" do
      ring1 = ExRingRing.make_from_keys([:a, :b, :c, :d, :e])
      ring2 = ExRingRing.add_node(ring1, Node.make(:f))

      items = Enum.map(1..100, &"item_#{&1}")

      same_count =
        Enum.count(items, fn item ->
          {:ok, n1} = ExRingRing.find_node(ring1, item)
          {:ok, n2} = ExRingRing.find_node(ring2, item)
          n1.key == n2.key
        end)

      assert same_count >= 80
    end

    test "minimal disruption when removing node" do
      ring1 = ExRingRing.make_from_keys([:a, :b, :c, :d, :e])
      ring2 = ExRingRing.remove_node(ring1, :c)

      items = Enum.map(1..100, &"item_#{&1}")

      same_count =
        Enum.count(items, fn item ->
          {:ok, n1} = ExRingRing.find_node(ring1, item)
          {:ok, n2} = ExRingRing.find_node(ring2, item)
          n1.key == n2.key
        end)

      assert same_count >= 80
    end
  end

  describe "Node weights" do
    test "higher weight nodes get more virtual nodes" do
      ring =
        ExRingRing.make([
          Node.make(:a, :a, weight: 1),
          Node.make(:b, :b, weight: 10)
        ])

      counts =
        Enum.reduce(1..1000, %{a: 0, b: 0}, fn _, acc ->
          {:ok, node} = ExRingRing.find_node(ring, "item_#{:rand.uniform(10000)}")
          Map.update!(acc, node.key, &(&1 + 1))
        end)

      assert counts.b > counts.a * 3
    end

    test "weight 0 makes node phantom (invisible to find_node)" do
      ring =
        ExRingRing.make([
          Node.make(:a, :a, weight: 1),
          Node.make(:b, :b, weight: 0)
        ])

      items = Enum.map(1..100, &"item_#{&1}")

      all_a =
        Enum.all?(items, fn item ->
          {:ok, node} = ExRingRing.find_node(ring, item)
          node.key == :a
        end)

      assert all_a
    end
  end

  describe "Different implementations" do
    test "static and dynamic give same results" do
      nodes = ExRingRing.list_to_nodes([:a, :b, :c, :d, :e])

      static_ring = ExRingRing.make(nodes, implementation: :static)
      dynamic_ring = ExRingRing.make(nodes, implementation: :dynamic)

      items = Enum.map(1..100, &"item_#{&1}")

      Enum.each(items, fn item ->
        {:ok, s_node} = ExRingRing.find_node(static_ring, item)
        {:ok, d_node} = ExRingRing.find_node(dynamic_ring, item)
        assert s_node.key == d_node.key
      end)
    end
  end

  describe "list_to_nodes" do
    test "converts keys to nodes" do
      nodes = ExRingRing.list_to_nodes([:a, :b, :c])
      assert length(nodes) == 3
      assert Enum.all?(nodes, &Node.is_node/1)
    end

    test "converts key-data pairs" do
      nodes = ExRingRing.list_to_nodes([{:a, "server_a"}, {:b, "server_b"}])
      assert Enum.find(nodes, fn n -> n.key == :a end).data == "server_a"
    end

    test "converts key-data-options tuples" do
      nodes = ExRingRing.list_to_nodes([{:a, "server_a", [weight: 2]}])
      assert Enum.find(nodes, fn n -> n.key == :a end).weight == 2
    end
  end
end
