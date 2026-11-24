defmodule ExRingRing.CoverageRemainingTest do
  use ExUnit.Case, async: true

  alias ExRingRing.Domain.Entities.Node
  alias ExRingRing.Application.UseCases.AddNodes
  alias ExRingRing.Infrastructure.HashRing.Base

  test "AddNodes single node clause" do
    ring = ExRingRing.make_from_keys([:a])
    new_ring = AddNodes.execute(ring, Node.make(:b))
    assert ExRingRing.get_node_count(new_ring) == 2
  end

  test "Node.make rejects non-list opts" do
    assert_raise ArgumentError, fn ->
      Node.make(:a, :b, :bad)
    end
  end

  test "HashConfig.new rejects non-list opts" do
    assert_raise ArgumentError, fn ->
      ExRingRing.Domain.ValueObjects.HashConfig.new(:bad)
    end
  end

  test "Base.get_hash_mask" do
    config = ExRingRing.Domain.ValueObjects.HashConfig.new()
    state = Base.make_base_state(config)

    assert Base.get_hash_mask(state) ==
             ExRingRing.Domain.ValueObjects.HashConfig.get_hash_mask(config)
  end

  test "Dynamic shrink branch via weight decrease" do
    ring = ExRingRing.make_from_keys([:a, :b], implementation: :dynamic, virtual_node_count: 8)
    ring = ExRingRing.add_node(ring, Node.make(:a, :a, 8))
    ring2 = ExRingRing.add_node(ring, Node.make(:a, :a, 1))
    # parity with fresh
    fresh = ExRingRing.make_from_keys([:a, :b], implementation: :dynamic, virtual_node_count: 8)

    for i <- 1..50 do
      {:ok, x} = ExRingRing.find_node(ring2, "i#{i}")
      {:ok, y} = ExRingRing.find_node(fresh, "i#{i}")
      assert x.key == y.key
    end
  end
end

defmodule ExRingRing.RingServerHealthOkTest do
  use ExUnit.Case, async: true

  test "health check all ok keeps nodes" do
    ring = ExRingRing.make_from_keys([:a, :b])

    {:ok, pid} =
      ExRingRing.RingServer.start_link(ring,
        health_check: fn _node -> :ok end,
        health_interval: 20
      )

    Process.sleep(60)
    assert length(ExRingRing.RingServer.get_nodes(pid)) == 2
    GenServer.stop(pid)
  end
end
