defmodule ExRingRing.Application.UseCases.AddNodes do
  @moduledoc """
  Use case for adding nodes to a hash ring.
  """
  alias ExRingRing.Domain.Entities.Node
  alias ExRingRing.Domain.Entities.Ring

  @doc """
  Adds nodes to the ring. Accepts a single node or a list of nodes.

  Raises `ArgumentError` if an element is not a `%Node{}` struct.
  """
  @spec execute(Ring.t(), [Node.t()] | Node.t()) :: Ring.t()
  def execute(ring, nodes) when is_list(nodes) do
    nodes = Enum.map(nodes, &validate_node!/1)
    impl = Ring.get_implementation(ring)
    state = Ring.get_state(ring)
    new_state = impl.add_nodes(nodes, state)
    Ring.update_state(ring, new_state)
  end

  def execute(ring, node) do
    execute(ring, [node])
  end

  defp validate_node!(%Node{} = node), do: node

  defp validate_node!(other) do
    raise ArgumentError,
          "expected %ExRingRing.Domain.Entities.Node{} struct, got: #{inspect(other)}"
  end
end
