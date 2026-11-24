defmodule ExRingRing.Persistence.Store do
  @moduledoc """
  Behaviour for pluggable ring persistence backends.

  A backend accepts a store reference (for example a file path) and exposes
  `save/3` and `load/2` following the file store contract.
  """

  alias ExRingRing.Domain.Entities.Ring

  @type store_ref :: term()

  @callback save(Ring.t(), store_ref(), keyword()) :: :ok | {:error, term()}
  @callback load(store_ref(), keyword()) :: {:ok, Ring.t()} | {:error, term()}
end
