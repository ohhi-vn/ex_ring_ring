defmodule ExRingRing.Infrastructure.HashAlgorithms.SHA do
  @moduledoc """
  SHA-1 hash algorithm implementation.
  """
  @behaviour ExRingRing.Domain.Services.HashAlgorithm

  @impl true
  def hash(data) do
    :crypto.hash(:sha, :erlang.term_to_binary(data))
    |> :crypto.bytes_to_integer()
  end

  @impl true
  def hash_byte_size, do: 20

  @impl true
  def algorithm_name, do: :sha
end
