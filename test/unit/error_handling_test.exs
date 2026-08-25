defmodule ExRingRing.ErrorHandlingTest do
  use ExUnit.Case, async: true

  alias ExRingRing.Domain.Entities.Node

  describe "ring creation validation" do
    test "raises on unknown implementation option" do
      assert_raise ArgumentError,
                   ~r/unsupported implementation: :dynami. Supported: :static, :dynamic/,
                   fn ->
                     ExRingRing.make_from_keys([:a], implementation: :dynami)
                   end
    end

    test "raises on non-atom implementation option" do
      assert_raise ArgumentError, ~r/unsupported implementation/, fn ->
        ExRingRing.make_from_keys([:a], implementation: "dynamic")
      end
    end

    test "raises when nodes list contains non-node terms" do
      assert_raise ArgumentError,
                   ~r/expected %ExRingRing.Domain.Entities.Node\{\} struct, got: :bare_key/,
                   fn ->
                     ExRingRing.make([Node.make(:a), :bare_key])
                   end
    end

    test "raises on unknown hash algorithm" do
      assert_raise ArgumentError, ~r/Unsupported algorithm/, fn ->
        ExRingRing.make_from_keys([:a], hash_algorithm: :sha512)
      end
    end

    test "raises on non-positive virtual_node_count" do
      assert_raise ArgumentError, ~r/virtual_node_count/, fn ->
        ExRingRing.make_from_keys([:a], virtual_node_count: -1)
      end
    end

    test "error messages identify the offending term" do
      message =
        catch_error(ExRingRing.add_node(ExRingRing.make([]), {:not, :a_node}))
        |> Exception.message()

      assert message =~ "{:not, :a_node}"
    end
  end

  describe "add_nodes validation" do
    test "raises when list contains non-node terms" do
      ring = ExRingRing.make_from_keys([:a])

      assert_raise ArgumentError, ~r/expected %ExRingRing.Domain.Entities.Node\{\} struct/, fn ->
        ExRingRing.add_nodes(ring, [Node.make(:b), :c])
      end
    end

    test "raises for a single non-node argument" do
      ring = ExRingRing.make_from_keys([:a])

      assert_raise ArgumentError, ~r/expected %ExRingRing.Domain.Entities.Node\{\} struct/, fn ->
        ExRingRing.add_node(ring, "just_a_string")
      end
    end
  end

  test "operations on a term that is not a ring fail fast" do
    assert_raise FunctionClauseError, fn ->
      ExRingRing.find_node(%{not: :a_ring}, "item")
    end
  end

  test "find_node on all-phantom ring returns :error instead of crashing" do
    ring = ExRingRing.make([Node.make(:standby, :s, weight: 0)])
    assert ExRingRing.find_node(ring, "item") == :error
  end

  test "collect_nodes on all-phantom ring returns empty list" do
    ring = ExRingRing.make([Node.make(:standby, :s, weight: 0)])
    assert ExRingRing.collect_nodes(ring, "item", 3) == []
  end

  test "negative collect count returns empty list rather than looping" do
    ring = ExRingRing.make_from_keys([:a, :b])
    assert ExRingRing.collect_nodes(ring, "item", -5) == []
  end

  test "tiny fractional weights never crash or hang either implementation" do
    tiny = Node.make(:tiny, :tiny, weight: 0.0001)

    for impl <- [:static, :dynamic] do
      ring = ExRingRing.make([tiny, Node.make(:normal, :normal, 1)], implementation: impl)

      assert {:ok, %Node{}} = ExRingRing.find_node(ring, "any_item")
      assert ExRingRing.collect_nodes(ring, "any_item", 10) |> length() == 2
    end
  end

  test "fractional-weight-only ring still routes every item" do
    ring =
      ExRingRing.make([
        Node.make(:a, :a, weight: 0.5),
        Node.make(:b, :b, weight: 0.25)
      ])

    owners =
      for i <- 1..100 do
        {:ok, node} = ExRingRing.find_node(ring, "frac_#{i}")
        node.key
      end

    assert Enum.uniq(owners) |> Enum.sort() == [:a, :b]
  end
end
