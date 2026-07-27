defmodule ExRingRing.Infrastructure.HashAlgorithms.MD5 do
  @moduledoc """
  MD5 hash algorithm implementation.
  """
  @behaviour ExRingRing.Domain.Services.HashAlgorithm

  @impl true
  def hash(data) do
    :crypto.hash(:md5, :erlang.term_to_binary(data))
    |> :crypto.bytes_to_integer()
  end

  @impl true
  def hash_byte_size, do: 16

  @impl true
  def algorithm_name, do: :md5
end
