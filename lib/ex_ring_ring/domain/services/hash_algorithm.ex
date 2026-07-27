defmodule ExRingRing.Domain.Services.HashAlgorithm do
  @moduledoc """
  Domain service behavior for hash algorithms.

  This defines the contract for hash algorithm implementations.
  """
  @callback hash(term()) :: non_neg_integer()
  @callback hash_byte_size() :: pos_integer()
  @callback algorithm_name() :: atom()
end
