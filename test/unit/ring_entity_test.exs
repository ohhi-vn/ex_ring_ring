defmodule ExRingRing.Domain.Entities.RingTest do
  use ExUnit.Case, async: true

  alias ExRingRing.Domain.Entities.{Node, Ring}
  alias ExRingRing.Domain.ValueObjects.HashConfig
  alias ExRingRing.Infrastructure.HashRing.Static

  defp ring do
    config = HashConfig.new()
    state = Static.make([Node.make(:a)], config)
    Ring.new(Static, state, config)
  end

  test "new/3 and getters" do
    r = ring()
    assert Ring.get_impl_module(r) == Static
    assert Ring.get_implementation(r) == Ring.get_impl_module(r)
    assert Ring.get_config(r) == HashConfig.new()
    assert %Node{key: :a} = Ring.get_impl_state(r).base.nodes[:a]
    assert Ring.get_state(r) == Ring.get_impl_state(r)
  end

  test "update_state/2 returns ring with new state" do
    r = ring()
    updated = Ring.update_state(r, :new_state)
    assert Ring.get_state(updated) == :new_state
    assert Ring.get_impl_module(updated) == Ring.get_impl_module(r)
  end

  test "is_ring/1" do
    assert Ring.is_ring(ring())
    refute Ring.is_ring(%{impl_module: :fake})
    refute Ring.is_ring(:not_a_ring)
  end
end
