defmodule ExRingRing.Application.UseCases.FindNode do
  @moduledoc """
  Use case for finding a node for an item in the hash ring.
  """
  alias ExRingRing.Domain.Entities.{Node, Ring}

  @doc """
  Finds the node responsible for the given item.
  """
  @spec execute(Ring.t(), term()) :: {:ok, Node.t()} | :error
  def execute(ring, item) do
    impl = Ring.get_implementation(ring)
    state = Ring.get_state(ring)

    case impl.get_non_phantom_node_count(state) do
      0 ->
        :error

      1 ->
        {:ok, first_active_node(impl, state)}

      _ ->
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

  defp first_active_node(impl, state) do
    impl.get_nodes(state)
    |> Map.values()
    |> Enum.find(fn node -> Node.get_weight(node) > 0 end)
  end
end
