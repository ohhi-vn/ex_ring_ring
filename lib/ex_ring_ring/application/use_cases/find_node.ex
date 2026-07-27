defmodule ExRingRing.Application.UseCases.FindNode do
  @moduledoc """
  Use case for finding a node for an item in the hash ring.
  """
  alias ExRingRing.Domain.Entities.Ring

  @doc """
  Finds the node responsible for the given item.
  """
  @spec execute(Ring.t(), term()) :: {:ok, ExRingRing.Domain.Entities.Node.t()} | :error
  def execute(ring, item) do
    impl = Ring.get_implementation(ring)
    state = Ring.get_state(ring)

    result =
      impl.fold(
        fn node, _acc -> {false, {:ok, node}} end,
        item,
        :error,
        state
      )

    case result do
      {:ok, node} -> {:ok, node}
      :error -> :error
    end
  end
end
