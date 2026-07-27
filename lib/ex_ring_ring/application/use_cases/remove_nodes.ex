defmodule ExRingRing.Application.UseCases.RemoveNodes do
  @moduledoc """
  Use case for removing nodes from a hash ring.
  """
  alias ExRingRing.Domain.Entities.Ring

  @doc """
  Removes nodes from the ring by their keys. Accepts a single key or a list of keys.
  """
  @spec execute(Ring.t(), [atom() | binary() | integer()] | atom() | binary() | integer()) :: Ring.t()
  def execute(ring, keys) when is_list(keys) do
    impl = Ring.get_implementation(ring)
    state = Ring.get_state(ring)
    new_state = impl.remove_nodes(keys, state)
    Ring.update_state(ring, new_state)
  end

  def execute(ring, key) do
    execute(ring, [key])
  end
end
