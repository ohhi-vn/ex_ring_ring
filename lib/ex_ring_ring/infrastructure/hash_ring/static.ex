defmodule ExRingRing.Infrastructure.HashRing.Static do
  @moduledoc """
  Static hash ring implementation using sorted array (tuple).

  Optimized for read-heavy workloads. Adding/removing nodes requires O(N log N) time
  but finding nodes is a guaranteed O(log N) lower-bound binary search.
  """
  @behaviour ExRingRing.Domain.Services.HashRing

  alias ExRingRing.Domain.Entities.Node
  alias ExRingRing.Domain.ValueObjects.{HashConfig, VirtualNode}
  alias ExRingRing.Infrastructure.HashRing.Base

  @type state :: %{
          vnodes: tuple(),
          base: Base.state(),
          vnodes_by_key: %{term() => [VirtualNode.t()]}
        }

  @doc """
  Creates a new static hash ring.
  """
  @spec make([Node.t()], HashConfig.t()) :: state()
  def make(nodes, config) do
    base = Base.make_base_state(config)
    base = nodes |> Enum.sort_by(&Node.get_key/1) |> Enum.reduce(base, &Base.add_node/2)

    vnodes_by_key = build_cache(base)
    vnodes = tuple_from_cache(vnodes_by_key)

    %{vnodes: vnodes, base: base, vnodes_by_key: vnodes_by_key}
  end

  @doc """
  Adds nodes to the ring.
  """
  @spec add_nodes([Node.t()], state()) :: state()
  def add_nodes(nodes, state) do
    base = Enum.reduce(nodes, state.base, &Base.add_node/2)

    vnodes_by_key =
      Enum.reduce(nodes, state.vnodes_by_key, fn node, cache ->
        Map.put(cache, Node.get_key(node), vnodes_for(node, base))
      end)

    %{state | vnodes: tuple_from_cache(vnodes_by_key), base: base, vnodes_by_key: vnodes_by_key}
  end

  @doc """
  Removes nodes from the ring.
  """
  @spec remove_nodes([atom() | binary() | integer()], state()) :: state()
  def remove_nodes(keys, state) do
    base = Enum.reduce(keys, state.base, &Base.remove_node/2)

    vnodes_by_key =
      Enum.reduce(keys, state.vnodes_by_key, fn key, cache -> Map.delete(cache, key) end)

    vnodes = filter_vnodes(state.vnodes, keys)
    %{state | vnodes: vnodes, base: base, vnodes_by_key: vnodes_by_key}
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
    vnodes = state.vnodes
    base = state.base

    node_count = Base.get_non_phantom_node_count(base)

    if node_count == 0 do
      acc
    else
      item_hash = Base.hash(item, base)
      start_pos = find_start_position(item_hash, vnodes)

      fold_successor_nodes(node_count, start_pos, vnodes, fun, acc, %{})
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

  defp build_cache(base) do
    Map.new(base.nodes, fn {key, node} -> {key, vnodes_for(node, base)} end)
  end

  defp vnodes_for(node, base) do
    vnode_count = Base.calc_virtual_node_count(node, base)
    Base.create_virtual_nodes(node, 0, vnode_count, base)
  end

  defp tuple_from_cache(vnodes_by_key) do
    vnodes_by_key
    |> Map.values()
    |> List.flatten()
    |> Enum.sort_by(&{&1.hash, &1.sequence})
    |> List.to_tuple()
  end

  defp filter_vnodes(vnodes, keys) do
    key_set = MapSet.new(keys)

    vnodes
    |> Tuple.to_list()
    |> Enum.reject(fn vnode -> MapSet.member?(key_set, VirtualNode.get_node_key(vnode)) end)
    |> List.to_tuple()
  end

  # Lower-bound binary search: returns the 1-based position of the first virtual
  # node whose hash is >= item_hash, or tuple_size + 1 when all hashes are lower
  # (the fold wraps around to the head of the ring). This matches the Dynamic
  # implementation's `iterator_from` semantics exactly.
  defp find_start_position(item_hash, vnodes) do
    find_start_position(item_hash, vnodes, 1, tuple_size(vnodes))
  end

  defp find_start_position(_item_hash, _vnodes, low, high) when low > high, do: low

  defp find_start_position(item_hash, vnodes, low, high) do
    mid = div(low + high, 2)

    if elem(vnodes, mid - 1).hash < item_hash do
      find_start_position(item_hash, vnodes, mid + 1, high)
    else
      find_start_position(item_hash, vnodes, low, mid - 1)
    end
  end

  defp fold_successor_nodes(0, _pos, _vnodes, _fun, acc, _seen), do: acc

  defp fold_successor_nodes(count, pos, vnodes, fun, acc, seen) when pos > tuple_size(vnodes) do
    fold_successor_nodes(count, 1, vnodes, fun, acc, seen)
  end

  defp fold_successor_nodes(count, pos, vnodes, fun, acc, seen) do
    vnode = elem(vnodes, pos - 1)
    node = vnode.node

    if is_map_key(seen, node) do
      fold_successor_nodes(count, pos + 1, vnodes, fun, acc, seen)
    else
      case fun.(node, acc) do
        {false, acc2} ->
          acc2

        {true, acc2} ->
          fold_successor_nodes(count - 1, pos + 1, vnodes, fun, acc2, Map.put(seen, node, true))
      end
    end
  end
end
