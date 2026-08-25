defmodule ExRingRing.Infrastructure.HashRing.Base do
  @moduledoc """
  Base module for hash ring implementations.

  Contains shared logic for hash calculation, virtual node management, and node state.
  """
  alias ExRingRing.Domain.Entities.Node
  alias ExRingRing.Domain.ValueObjects.HashConfig
  alias ExRingRing.Domain.ValueObjects.VirtualNode
  alias ExRingRing.Infrastructure.HashAlgorithms

  @type state :: %{
          nodes: %{term() => Node.t()},
          phantom_count: non_neg_integer(),
          virtual_node_count: pos_integer(),
          hash_mask: non_neg_integer(),
          hash_algorithm: atom()
        }

  @doc """
  Creates base state from hash config.
  """
  # The returned map always starts as the empty/zero-valued shape of `state()`,
  # so Dialyzer's success typing is narrower than the declared spec by design.
  @dialyzer {:nowarn_function, make_base_state: 1}
  @spec make_base_state(HashConfig.t()) :: state()
  def make_base_state(config) do
    %{
      nodes: %{},
      phantom_count: 0,
      virtual_node_count: HashConfig.get_virtual_node_count(config),
      hash_mask: HashConfig.get_hash_mask(config),
      hash_algorithm: HashConfig.get_algorithm(config)
    }
  end

  @doc """
  Gets all nodes.
  """
  @spec get_nodes(state()) :: %{term() => Node.t()}
  def get_nodes(%{nodes: nodes}), do: nodes

  @doc """
  Gets non-phantom node count.
  """
  @spec get_non_phantom_node_count(state()) :: non_neg_integer()
  def get_non_phantom_node_count(%{nodes: nodes, phantom_count: phantom_count}) do
    map_size(nodes) - phantom_count
  end

  @doc """
  Gets hash mask.
  """
  @spec get_hash_mask(state()) :: non_neg_integer()
  def get_hash_mask(%{hash_mask: mask}), do: mask

  @doc """
  Calculates hash for a term.
  """
  @spec hash(term(), state()) :: non_neg_integer()
  def hash(term, %{hash_mask: mask, hash_algorithm: algo}) do
    :erlang.band(HashAlgorithms.hash(algo, term), mask)
  end

  @doc """
  Calculates virtual node count for a node.

  Delegates to `HashConfig.calc_virtual_node_count/2`: positive weights yield at
  least one virtual node, zero weights (phantom nodes) yield none.
  """
  @spec calc_virtual_node_count(Node.t(), state()) :: non_neg_integer()
  def calc_virtual_node_count(node, %{virtual_node_count: base_count}) do
    HashConfig.calc_virtual_node_count(base_count, Node.get_weight(node))
  end

  @doc """
  Adds a node to base state, replacing any existing node with the same key.
  """
  @spec add_node(Node.t(), state()) :: state()
  def add_node(node, state) do
    key = Node.get_key(node)
    {replaced, nodes} = Map.pop(state.nodes, key)

    phantom_count =
      state.phantom_count - phantom_score(replaced) + phantom_score(node)

    %{state | nodes: Map.put(nodes, key, node), phantom_count: phantom_count}
  end

  @doc """
  Removes a node from base state. Removing an absent key is a no-op.
  """
  @spec remove_node(atom() | binary() | integer(), state()) :: state()
  def remove_node(key, state) do
    case Map.pop(state.nodes, key) do
      {nil, _nodes} ->
        state

      {removed, nodes} ->
        %{state | nodes: nodes, phantom_count: state.phantom_count - phantom_score(removed)}
    end
  end

  @doc """
  Creates virtual nodes for a node.
  """
  @spec create_virtual_nodes(Node.t(), non_neg_integer(), non_neg_integer(), state()) :: [
          VirtualNode.t()
        ]
  def create_virtual_nodes(node, start, end_seq, base) when start < end_seq do
    key = Node.get_key(node)

    for seq <- start..(end_seq - 1) do
      hash = hash({seq, key}, base)
      VirtualNode.new(hash, seq, node)
    end
  end

  def create_virtual_nodes(_node, _start, _end_seq, _base) do
    []
  end

  @spec phantom_score(Node.t() | nil) :: 0 | 1
  defp phantom_score(nil), do: 0

  defp phantom_score(%Node{} = node) do
    if Node.get_weight(node) > 0, do: 0, else: 1
  end
end
