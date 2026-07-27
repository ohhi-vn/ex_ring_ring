defmodule ExRingRing.Application.UseCases.CollectNodes do
  @moduledoc """
  Use case for collecting multiple nodes for an item (for replication).
  """
  alias ExRingRing.Domain.Entities.Ring

  @doc """
  Collects N nodes for the given item in order of priority.
  """
  @spec execute(Ring.t(), term(), non_neg_integer()) :: [ExRingRing.Domain.Entities.Node.t()]
  def execute(ring, item, count) do
    impl = Ring.get_implementation(ring)
    state = Ring.get_state(ring)

    {_, nodes} =
      impl.fold(
        fn node, {remaining, acc} ->
          if remaining <= 0 do
            {false, {remaining, acc}}
          else
            {remaining > 1, {remaining - 1, [node | acc]}}
          end
        end,
        item,
        {count, []},
        state
      )

    Enum.reverse(nodes)
  end
end
