defmodule ExRingRing.Application.UseCases.CreateRing do
  @moduledoc """
  Use case for creating a new hash ring.
  """
  alias ExRingRing.Domain.Entities.{Node, Ring}
  alias ExRingRing.Domain.ValueObjects.HashConfig
  alias ExRingRing.Infrastructure.HashRing.{Static, Dynamic}

  @doc """
  Creates a new hash ring with the given nodes and options.
  """
  @spec call([Node.t() | keyword()], keyword()) :: Ring.t()
  def call(nodes, opts \\ []) do
    config = HashConfig.new(opts)
    implementation = get_implementation(opts)

    state = implementation.make(nodes, config)
    Ring.new(implementation, state, config)
  end

  @doc """
  Creates a ring from a list of keys.
  """
  @spec call_from_keys([term()], keyword()) :: Ring.t()
  def call_from_keys(keys, opts \\ []) do
    nodes = Enum.map(keys, &Node.make/1)
    call(nodes, opts)
  end

  defp get_implementation(opts) do
    case Keyword.get(opts, :implementation) do
      :dynamic -> Dynamic
      _ -> Static
    end
  end
end
