defmodule ExRingRing.Infrastructure.HashAlgorithms.CRC32 do
  @moduledoc """
  CRC32 hash algorithm implementation.
  """
  @behaviour ExRingRing.Domain.Services.HashAlgorithm

  @impl true
  def hash(data) do
    :erlang.crc32(:erlang.term_to_binary(data))
  end

  @impl true
  def hash_byte_size, do: 4

  @impl true
  def algorithm_name, do: :crc32
end
