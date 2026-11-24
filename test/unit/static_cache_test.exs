defmodule ExRingRing.StaticCacheTest do
  use ExUnit.Case, async: true

  alias ExRingRing.Domain.Entities.Node

  test "cached vnodes stay consistent with a freshly built ring after churn" do
    ring = ExRingRing.make_from_keys([:a, :b, :c])

    ring = ExRingRing.add_node(ring, Node.make(:d, "data_d", weight: 2))
    ring = ExRingRing.add_node(ring, Node.make(:b, "new_b", weight: 3))
    ring = ExRingRing.remove_node(ring, :a)
    ring = ExRingRing.add_node(ring, Node.make(:e, "data_e", weight: 0))

    nodes = ExRingRing.get_nodes(ring)
    fresh = ExRingRing.make(nodes)

    assert ring.impl_state.vnodes == fresh.impl_state.vnodes
    assert Map.keys(ring.impl_state.vnodes_by_key) == Map.keys(ring.impl_state.base.nodes)

    for item <- Enum.map(1..200, &"item_#{&1}") do
      assert ExRingRing.find_node(ring, item) == ExRingRing.find_node(fresh, item)
      assert ExRingRing.collect_nodes(ring, item, 3) == ExRingRing.collect_nodes(fresh, item, 3)
    end
  end

  test "remove prunes cache entries" do
    ring = ExRingRing.make_from_keys([:a, :b, :c])
    ring = ExRingRing.remove_nodes(ring, [:a, :c])

    assert Map.keys(ring.impl_state.vnodes_by_key) == Map.keys(ring.impl_state.base.nodes)
    assert Map.keys(ring.impl_state.vnodes_by_key) == [:b]
  end
end
