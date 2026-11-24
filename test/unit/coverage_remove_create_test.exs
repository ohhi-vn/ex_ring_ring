defmodule ExRingRing.CoverageRemoveCreateTest do
  use ExUnit.Case, async: true

  alias ExRingRing.Application.UseCases.{CreateRing, RemoveNodes}
  alias ExRingRing.Domain.Entities.Ring

  test "RemoveNodes single key clause" do
    ring = ExRingRing.make_from_keys([:a, :b])
    new_ring = RemoveNodes.execute(ring, :a)
    assert ExRingRing.get_node_count(new_ring) == 1
  end

  test "CreateRing non-list opts raises" do
    assert_raise ArgumentError, fn ->
      CreateRing.call([ExRingRing.Domain.Entities.Node.make(:a)], :bad)
    end
  end

  test "CreateRing call_from_keys" do
    ring = CreateRing.call_from_keys([:x, :y])
    assert ExRingRing.get_node_count(ring) == 2
  end
end
