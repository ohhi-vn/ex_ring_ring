defmodule ExRingRing.Domain.ValueObjects.VirtualNodeTest do
  use ExUnit.Case, async: true

  alias ExRingRing.Domain.Entities.Node
  alias ExRingRing.Domain.ValueObjects.VirtualNode

  defp vnode(hash, seq), do: VirtualNode.new(hash, seq, Node.make(:a))

  test "new/3 and getters" do
    node = Node.make(:k, "d", 2)
    vn = VirtualNode.new(42, 1, node)

    assert VirtualNode.get_hash(vn) == 42
    assert VirtualNode.get_sequence(vn) == 1
    assert VirtualNode.get_node(vn) == node
    assert VirtualNode.get_node_key(vn) == :k
  end

  test "compare/2 orders by hash first" do
    assert VirtualNode.compare(vnode(1, 9), vnode(2, 0)) == :lt
    assert VirtualNode.compare(vnode(2, 0), vnode(1, 9)) == :gt
  end

  test "compare/2 breaks hash ties by sequence" do
    assert VirtualNode.compare(vnode(5, 1), vnode(5, 2)) == :lt
    assert VirtualNode.compare(vnode(5, 2), vnode(5, 1)) == :gt
    assert VirtualNode.compare(vnode(5, 1), vnode(5, 1)) == :eq
  end

  test "less_than/2 and greater_than/2" do
    assert VirtualNode.less_than(vnode(1, 0), vnode(2, 0))
    refute VirtualNode.less_than(vnode(2, 0), vnode(2, 0))
    assert VirtualNode.greater_than(vnode(2, 0), vnode(1, 0))
    refute VirtualNode.greater_than(vnode(1, 0), vnode(1, 0))
  end
end
