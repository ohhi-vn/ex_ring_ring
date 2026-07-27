defmodule ExRingRing.Domain.ValueObjects.VirtualNode do
  @moduledoc """
  Value object representing a virtual node in the hash ring.

  A virtual node has a hash value, sequence number, and references a physical node.
  """
  @enforce_keys [:hash, :sequence, :node]
  defstruct [:hash, :sequence, :node]

  @type t :: %__MODULE__{
          hash: non_neg_integer(),
          sequence: non_neg_integer(),
          node: ExRingRing.Domain.Entities.Node.t()
        }

  @doc """
  Creates a new virtual node.
  """
  @spec new(non_neg_integer(), non_neg_integer(), ExRingRing.Domain.Entities.Node.t()) :: t()
  def new(hash, sequence, node) do
    %__MODULE__{hash: hash, sequence: sequence, node: node}
  end

  @doc """
  Gets the virtual node hash.
  """
  @spec get_hash(t()) :: non_neg_integer()
  def get_hash(%__MODULE__{hash: hash}), do: hash

  @doc """
  Gets the virtual node sequence.
  """
  @spec get_sequence(t()) :: non_neg_integer()
  def get_sequence(%__MODULE__{sequence: seq}), do: seq

  @doc """
  Gets the physical node.
  """
  @spec get_node(t()) :: ExRingRing.Domain.Entities.Node.t()
  def get_node(%__MODULE__{node: node}), do: node

  @doc """
  Gets the node key from the physical node.
  """
  @spec get_node_key(t()) :: term()
  def get_node_key(%__MODULE__{node: node}), do: node.key

  @doc """
  Compares two virtual nodes by hash, then sequence.
  """
  @spec compare(t(), t()) :: :lt | :eq | :gt
  def compare(a, b) do
    cond do
      a.hash < b.hash -> :lt
      a.hash > b.hash -> :gt
      a.sequence < b.sequence -> :lt
      a.sequence > b.sequence -> :gt
      true -> :eq
    end
  end

  @doc """
  Checks if virtual node a is less than b.
  """
  @spec less_than(t(), t()) :: boolean()
  def less_than(a, b), do: compare(a, b) == :lt

  @doc """
  Checks if virtual node a is greater than b.
  """
  @spec greater_than(t(), t()) :: boolean()
  def greater_than(a, b), do: compare(a, b) == :gt
end
