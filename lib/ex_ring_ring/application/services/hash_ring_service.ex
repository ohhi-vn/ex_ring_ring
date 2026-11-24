defmodule ExRingRing.Application.Services.HashRingService do
  @moduledoc """
  Application service for hash ring operations.

  This is the main entry point for the application layer.
  """
  alias ExRingRing.Application.UseCases.{
    AddNodes,
    CollectNodes,
    CreateRing,
    FindNode,
    RemoveNodes
  }

  alias ExRingRing.Domain.Entities.{Node, Ring}
  alias ExRingRing.Telemetry

  @doc """
  Creates a new hash ring.
  """
  @spec create_ring([Node.t()], keyword()) :: Ring.t()
  def create_ring(nodes, opts \\ []) do
    ring = CreateRing.call(nodes, opts)
    emit_make(ring)
    ring
  end

  @doc """
  Creates a new hash ring from keys.
  """
  @spec create_ring_from_keys([term()], keyword()) :: Ring.t()
  def create_ring_from_keys(keys, opts \\ []) do
    ring = CreateRing.call_from_keys(keys, opts)
    emit_make(ring)
    ring
  end

  @doc """
  Adds nodes to the ring.
  """
  @spec add_nodes(Ring.t(), [Node.t()]) :: Ring.t()
  def add_nodes(ring, nodes) do
    new_ring = AddNodes.execute(ring, nodes)

    Telemetry.emit(
      [:ex_ring_ring, :add_nodes],
      %{node_count: get_node_count(new_ring)},
      metadata(ring, new_ring)
    )

    new_ring
  end

  @doc """
  Adds a single node to the ring.
  """
  @spec add_node(Ring.t(), Node.t()) :: Ring.t()
  def add_node(ring, node) do
    add_nodes(ring, [node])
  end

  @doc """
  Removes nodes from the ring.
  """
  @spec remove_nodes(Ring.t(), [term()]) :: Ring.t()
  def remove_nodes(ring, keys) do
    new_ring = RemoveNodes.execute(ring, keys)

    Telemetry.emit(
      [:ex_ring_ring, :remove_nodes],
      %{node_count: get_node_count(new_ring)},
      metadata(ring, new_ring)
    )

    new_ring
  end

  @doc """
  Removes a single node from the ring.
  """
  @spec remove_node(Ring.t(), term()) :: Ring.t()
  def remove_node(ring, key) do
    remove_nodes(ring, [key])
  end

  @doc """
  Finds the node responsible for an item.
  """
  @spec find_node(Ring.t(), term()) :: {:ok, Node.t()} | :error
  def find_node(ring, item) do
    Telemetry.span([:ex_ring_ring, :find_node], metadata_for(ring), fn ->
      FindNode.execute(ring, item)
    end)
  end

  @doc """
  Collects N nodes for an item (for replication).
  """
  @spec collect_nodes(Ring.t(), term(), non_neg_integer()) :: [Node.t()]
  def collect_nodes(ring, item, count) do
    Telemetry.span([:ex_ring_ring, :collect_nodes], metadata_for(ring), fn ->
      CollectNodes.execute(ring, item, count)
    end)
  end

  @doc """
  Gets all nodes in the ring.
  """
  @spec get_nodes(Ring.t()) :: [Node.t()]
  def get_nodes(ring) do
    impl = Ring.get_implementation(ring)
    state = Ring.get_state(ring)
    Map.values(impl.get_nodes(state))
  end

  @doc """
  Gets the node count (including phantom nodes).
  """
  @spec get_node_count(Ring.t()) :: non_neg_integer()
  def get_node_count(ring) do
    impl = Ring.get_implementation(ring)
    map_size(impl.get_nodes(Ring.get_state(ring)))
  end

  @doc """
  Checks if ring is empty.
  """
  @spec empty?(Ring.t()) :: boolean()
  def empty?(ring) do
    get_node_count(ring) == 0
  end

  defp emit_make(ring) do
    Telemetry.emit(
      [:ex_ring_ring, :make],
      %{node_count: get_node_count(ring)},
      metadata_for(ring)
    )
  end

  defp metadata_for(ring) do
    %{
      implementation: Ring.get_implementation(ring),
      algorithm:
        Ring.get_config(ring) |> ExRingRing.Domain.ValueObjects.HashConfig.get_algorithm()
    }
  end

  defp metadata(_old_ring, new_ring), do: metadata_for(new_ring)
end
