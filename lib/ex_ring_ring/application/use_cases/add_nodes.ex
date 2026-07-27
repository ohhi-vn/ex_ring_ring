defmodule ExRingRing.Application.UseCases.AddNodes do
  @moduledoc """
  Use case for adding nodes to a hash ring.
  """
  alias ExRingRing.Domain.Entities.Node
  alias ExRingRing.Domain.Entities.Ring

  @doc """
  Adds nodes to the ring. Accepts a single node or a list of nodes.
  """
  @spec execute(Ring.t(), [Node.t()] | Node.t()) :: Ring.t()
  def execute(ring, nodes) when is_list(nodes) do
    impl = Ring.get_implementation(ring)
    state = Ring.get_state(ring)
    new_state = impl.add_nodes(nodes, state)
    Ring.update_state(ring, new_state)
  end

  def execute(ring, node) do
    execute(ring, [node])
  end
end
