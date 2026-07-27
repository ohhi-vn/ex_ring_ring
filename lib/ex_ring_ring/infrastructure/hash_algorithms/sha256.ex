defmodule ExRingRing.Infrastructure.HashAlgorithms.SHA256 do
  @moduledoc """
  SHA-256 hash algorithm implementation.
  """
  @behaviour ExRingRing.Domain.Services.HashAlgorithm

  @impl true
  def hash(data) do
    :crypto.hash(:sha256, :erlang.term_to_binary(data))
    |> :crypto.bytes_to_integer()
  end

  @impl true
  def hash_byte_size, do: 32

  @impl true
  def algorithm_name, do: :sha256
end
