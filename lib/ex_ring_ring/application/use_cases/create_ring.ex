defmodule ExRingRing.Application.UseCases.CreateRing do
  @moduledoc """
  Use case for creating a new hash ring.
  """
  alias ExRingRing.Domain.Entities.{Node, Ring}
  alias ExRingRing.Domain.ValueObjects.HashConfig
  alias ExRingRing.Infrastructure.HashRing.{Dynamic, Static}

  @doc """
  Creates a new hash ring with the given nodes and options.

  Raises `ArgumentError` for invalid options (unknown algorithm or implementation,
  non-positive counts) and for list elements that are not `%Node{}` structs.
  """
  @spec call([Node.t()], keyword()) :: Ring.t()
  def call(nodes, opts \\ [])

  def call(nodes, opts) when is_list(opts) do
    config = HashConfig.new(opts)
    implementation = get_implementation(Keyword.get(opts, :implementation))
    nodes = Enum.map(nodes, &validate_node!/1)

    state = implementation.make(nodes, config)
    Ring.new(implementation, state, config)
  end

  def call(_nodes, opts) do
    raise ArgumentError, "opts must be a keyword list, got: #{inspect(opts)}"
  end

  @doc """
  Creates a ring from a list of keys.
  """
  @spec call_from_keys([term()], keyword()) :: Ring.t()
  def call_from_keys(keys, opts \\ []) do
    nodes = Enum.map(keys, &Node.make/1)
    call(nodes, opts)
  end

  defp get_implementation(nil), do: Static
  defp get_implementation(:static), do: Static
  defp get_implementation(:dynamic), do: Dynamic

  defp get_implementation(other) do
    raise ArgumentError,
          "unsupported implementation: #{inspect(other)}. Supported: :static, :dynamic"
  end

  defp validate_node!(%Node{} = node), do: node

  defp validate_node!(other) do
    raise ArgumentError,
          "expected %ExRingRing.Domain.Entities.Node{} struct, got: #{inspect(other)}"
  end
end
