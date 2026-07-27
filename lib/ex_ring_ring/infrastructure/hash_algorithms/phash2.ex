defmodule ExRingRing.Infrastructure.HashAlgorithms.PHash2 do
  @moduledoc """
  Erlang phash2 hash algorithm implementation.
  """
  @behaviour ExRingRing.Domain.Services.HashAlgorithm

  @impl true
  def hash(data) do
    :erlang.phash2(data, :erlang.bsl(1, 32))
  end

  @impl true
  def hash_byte_size, do: 4

  @impl true
  def algorithm_name, do: :phash2
end
