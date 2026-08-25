defmodule ExRingRing.Domain.Entities.NodeTest do
  use ExUnit.Case, async: true

  alias ExRingRing.Domain.Entities.Node

  describe "make/1" do
    test "defaults data to key and weight to 1" do
      node = Node.make(:test)
      assert node.key == :test
      assert node.data == :test
      assert node.weight == 1
    end
  end

  describe "make/2" do
    test "sets key and data with default weight" do
      node = Node.make(:test, "data")
      assert node.key == :test
      assert node.data == "data"
      assert node.weight == 1
    end
  end

  describe "make/3" do
    test "accepts integer weight" do
      assert Node.make(:test, "data", 5).weight == 5
    end

    test "accepts float weight" do
      assert Node.make(:test, "data", 0.5).weight == 0.5
    end

    test "accepts zero weight (phantom)" do
      assert Node.make(:test, "data", 0).weight == 0
    end

    test "rejects negative weight" do
      assert_raise ArgumentError, "weight must be >= 0, got: -1", fn ->
        Node.make(:test, "data", -1)
      end
    end
  end

  describe "make/3 with options" do
    test "reads weight from opts" do
      assert Node.make(:test, "data", weight: 3).weight == 3
    end

    test "defaults weight to 1 when opts omit it" do
      assert Node.make(:test, "data", []).weight == 1
    end

    test "propagates invalid weight from opts" do
      assert_raise ArgumentError, fn ->
        Node.make(:test, "data", weight: -2)
      end
    end
  end

  test "is_node/1" do
    assert Node.is_node(Node.make(:test))
    refute Node.is_node(:not_a_node)
    refute Node.is_node(%{key: :fake, data: nil, weight: 1})
  end

  test "getters" do
    node = Node.make(:k, "payload", 2)
    assert Node.get_key(node) == :k
    assert Node.get_data(node) == "payload"
    assert Node.get_weight(node) == 2
  end
end
