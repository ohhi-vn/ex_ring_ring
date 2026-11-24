defmodule ExRingRing.Domain.Entities.Node do
  @moduledoc """
  Represents a node in the consistent hash ring.

  A node has a key (used for hashing), data (user-defined payload), and weight
  (used to determine virtual node count).
  """
  @enforce_keys [:key, :data, :weight]
  defstruct [:key, :data, :weight]

  @type t :: %__MODULE__{
          key: term(),
          data: term(),
          weight: number()
        }

  @doc """
  Creates a new node with the given key.
  """
  @spec make(term()) :: t()
  def make(key), do: make(key, key)

  @doc """
  Creates a new node with the given key and data.
  """
  @spec make(term(), term()) :: t()
  def make(key, data), do: make(key, data, 1)

  @doc """
  Creates a new node with the given key, data, and weight or options.
  """
  @spec make(term(), term(), number() | keyword()) :: t()
  def make(key, data, weight) when is_number(weight) and weight >= 0 do
    %__MODULE__{key: key, data: data, weight: weight}
  end

  def make(_key, _data, weight) when is_number(weight) do
    raise ArgumentError, "weight must be >= 0, got: #{inspect(weight)}"
  end

  @spec make(term(), term(), keyword()) :: t()
  def make(key, data, opts) when is_list(opts) do
    weight = Keyword.get(opts, :weight, 1)
    make(key, data, weight)
  end

  def make(_key, _data, opts) do
    raise ArgumentError, "opts must be a keyword list, got: #{inspect(opts)}"
  end

  @doc """
  Checks if the given term is a valid node.
  """
  @spec is_node(term()) :: boolean()
  def is_node(%__MODULE__{}), do: true
  def is_node(_), do: false

  @doc """
  Gets the node key.
  """
  @spec get_key(t()) :: term()
  def get_key(%__MODULE__{key: key}), do: key

  @doc """
  Gets the node data.
  """
  @spec get_data(t()) :: term()
  def get_data(%__MODULE__{data: data}), do: data

  @doc """
  Gets the node weight.
  """
  @spec get_weight(t()) :: number()
  def get_weight(%__MODULE__{weight: weight}), do: weight
end
