defmodule ExRingRing.Infrastructure.HashRing.Dynamic do
  @moduledoc """
  Dynamic hash ring implementation using balanced tree (gb_trees).

  Optimized for write-heavy workloads. Adding/removing nodes is O(log N)
  but finding nodes is slightly slower than static implementation.
  """
  @behaviour ExRingRing.Domain.Services.HashRing

  alias ExRingRing.Domain.Entities.Node
  alias ExRingRing.Domain.ValueObjects.{HashConfig, VirtualNode}
  alias ExRingRing.Infrastructure.HashRing.Base

  @type state :: %{
          vnodes: :gb_trees.tree(),
          base: Base.state()
        }

  @doc """
  Creates a new dynamic hash ring.
  """
  @spec make([Node.t()], HashConfig.t()) :: state()
  def make(nodes, config) do
    base = Base.make_base_state(config)
    vnodes = :gb_trees.empty()

    state = %{vnodes: vnodes, base: base}
    nodes |> Enum.sort_by(&Node.get_key/1) |> Enum.reduce(state, &add_node/2)
  end

  @doc """
  Adds nodes to the ring.
  """
  @spec add_nodes([Node.t()], state()) :: state()
  def add_nodes(nodes, state) do
    Enum.reduce(nodes, state, &add_node/2)
  end

  @doc """
  Removes nodes from the ring.
  """
  @spec remove_nodes([atom() | binary() | integer()], state()) :: state()
  def remove_nodes(keys, state) do
    Enum.reduce(keys, state, &remove_node/2)
  end

  @doc """
  Gets all nodes.
  """
  @spec get_nodes(state()) :: %{term() => Node.t()}
  def get_nodes(state), do: Base.get_nodes(state.base)

  @doc """
  Folds over nodes starting from item's position.
  """
  @spec fold(fun(), term(), term(), state()) :: term()
  def fold(fun, item, acc, state) do
    base = state.base
    vnodes = state.vnodes

    node_count = Base.get_non_phantom_node_count(base)

    if node_count == 0 do
      acc
    else
      item_hash = Base.hash(item, base)
      start_pos = find_start_position(item_hash, vnodes)

      fold_successor_nodes(node_count, start_pos, vnodes, fun, acc, :gb_sets.empty())
    end
  end

  @doc """
  Gets non-phantom node count.
  """
  @spec get_non_phantom_node_count(state()) :: non_neg_integer()
  def get_non_phantom_node_count(state), do: Base.get_non_phantom_node_count(state.base)

  @doc """
  Hashes an item.
  """
  @spec hash(term(), state()) :: non_neg_integer()
  def hash(item, state), do: Base.hash(item, state.base)

  # Private functions

  defp add_node(node, state) do
    base = state.base
    existing = Map.get(base.nodes, Node.get_key(node))
    vnode_count = Base.calc_virtual_node_count(node, base)

    vnodes = update_vnodes(node, existing, vnode_count, state.vnodes, base)
    base = Base.add_node(node, base)
    %{state | vnodes: vnodes, base: base}
  end

  defp update_vnodes(node, nil, vnode_count, vnodes, base) do
    node
    |> Base.create_virtual_nodes(0, vnode_count, base)
    |> insert_vnodes(vnodes)
  end

  defp update_vnodes(node, old_node, vnode_count, vnodes, base) do
    old_count = Base.calc_virtual_node_count(old_node, base)

    if old_count <= vnode_count do
      node
      |> Base.create_virtual_nodes(old_count, vnode_count, base)
      |> insert_vnodes(vnodes)
    else
      remove_virtual_nodes(Node.get_key(node), vnodes, vnode_count, old_count, base)
    end
  end

  defp insert_vnodes(new_vnodes, vnodes) do
    Enum.reduce(new_vnodes, vnodes, fn vnode, acc ->
      :gb_trees.insert(vnode_to_key(vnode), vnode, acc)
    end)
  end

  defp remove_node(key, state) do
    base = state.base
    old_node = Map.get(base.nodes, key)
    old_count = if old_node, do: Base.calc_virtual_node_count(old_node, base), else: 0
    vnodes = remove_virtual_nodes(key, state.vnodes, 0, old_count, base)
    base = Base.remove_node(key, base)
    %{state | vnodes: vnodes, base: base}
  end

  defp find_start_position(item_hash, vnodes) do
    key = {item_hash, -1, nil}
    :gb_trees.iterator_from(key, vnodes)
  end

  defp fold_successor_nodes(0, _pos, _vnodes, _fun, acc, _seen), do: acc

  defp fold_successor_nodes(count, pos, vnodes, fun, acc, seen) do
    case :gb_trees.next(pos) do
      :none ->
        head = :gb_trees.iterator(vnodes)
        fold_successor_nodes(count, head, vnodes, fun, acc, seen)

      {_, vnode, next} ->
        visit_vnode(count, next, vnode, vnodes, fun, acc, seen)
    end
  end

  defp visit_vnode(count, next, vnode, vnodes, fun, acc, seen) do
    node = VirtualNode.get_node(vnode)

    if :gb_sets.is_member(node, seen) do
      fold_successor_nodes(count, next, vnodes, fun, acc, seen)
    else
      apply_fun(count, next, node, vnodes, fun, acc, seen)
    end
  end

  defp apply_fun(count, next, node, vnodes, fun, acc, seen) do
    case fun.(node, acc) do
      {false, acc2} ->
        acc2

      {true, acc2} ->
        fold_successor_nodes(count - 1, next, vnodes, fun, acc2, :gb_sets.add(node, seen))
    end
  end

  defp remove_virtual_nodes(_key, vnodes, start, end_seq, _base) when start >= end_seq do
    vnodes
  end

  defp remove_virtual_nodes(key, vnodes, seq, end_seq, base) do
    hash = Base.hash({seq, key}, base)
    vnode_key = {hash, seq, key}

    vnodes =
      case :gb_trees.lookup(vnode_key, vnodes) do
        {:value, _} -> :gb_trees.delete(vnode_key, vnodes)
        :none -> vnodes
      end

    remove_virtual_nodes(key, vnodes, seq + 1, end_seq, base)
  end

  defp vnode_to_key(vnode) do
    {VirtualNode.get_hash(vnode), VirtualNode.get_sequence(vnode),
     VirtualNode.get_node_key(vnode)}
  end
end
