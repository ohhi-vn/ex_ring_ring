defmodule ExRingRing.Domain.ValueObjects.HashConfig do
  @moduledoc """
  Value object representing hash ring configuration.
  """
  @enforce_keys [:algorithm, :virtual_node_count, :max_hash_byte_size]
  defstruct [:algorithm, :virtual_node_count, :max_hash_byte_size, :hash_mask]

  alias ExRingRing.Infrastructure.HashAlgorithms

  @type t :: %__MODULE__{
          algorithm: atom(),
          virtual_node_count: pos_integer(),
          max_hash_byte_size: pos_integer(),
          hash_mask: non_neg_integer()
        }

  @default_algorithm :md5
  @default_virtual_node_count 256
  @default_max_hash_byte_size 4

  @doc """
  Creates a new hash configuration.

  Accepts `:hash_algorithm` (canonical, matches the public API docs) and
  `:algorithm` as an alias. Raises `ArgumentError` on invalid values.
  """
  @spec new(keyword()) :: t()
  def new(opts \\ [])

  def new(opts) when is_list(opts) do
    algorithm = resolve_algorithm(opts)
    virtual_node_count = Keyword.get(opts, :virtual_node_count, @default_virtual_node_count)
    max_hash_byte_size = Keyword.get(opts, :max_hash_byte_size, @default_max_hash_byte_size)

    validate_algorithm!(algorithm)
    validate_positive_integer!(virtual_node_count, :virtual_node_count)
    validate_positive_integer!(max_hash_byte_size, :max_hash_byte_size)

    algo_byte_size = HashAlgorithms.hash_byte_size(algorithm)
    actual_max_byte_size = min(max_hash_byte_size, algo_byte_size)
    hash_mask = :erlang.bsl(1, actual_max_byte_size * 8) - 1

    %__MODULE__{
      algorithm: algorithm,
      virtual_node_count: virtual_node_count,
      max_hash_byte_size: actual_max_byte_size,
      hash_mask: hash_mask
    }
  end

  def new(opts) do
    raise ArgumentError, "opts must be a keyword list, got: #{inspect(opts)}"
  end

  @doc """
  Gets the hash algorithm.
  """
  @spec get_algorithm(t()) :: atom()
  def get_algorithm(%__MODULE__{algorithm: algo}), do: algo

  @doc """
  Gets the virtual node count.
  """
  @spec get_virtual_node_count(t()) :: pos_integer()
  def get_virtual_node_count(%__MODULE__{virtual_node_count: count}), do: count

  @doc """
  Gets the max hash byte size.
  """
  @spec get_max_hash_byte_size(t()) :: pos_integer()
  def get_max_hash_byte_size(%__MODULE__{max_hash_byte_size: size}), do: size

  @doc """
  Gets the hash mask.
  """
  @spec get_hash_mask(t()) :: non_neg_integer()
  def get_hash_mask(%__MODULE__{hash_mask: mask}), do: mask

  @doc """
  Calculates virtual node count for a node based on its weight, or for a raw
  base count and weight pair.

  Weight `0` (phantom node) yields `0` virtual nodes. Any positive weight yields
  at least one virtual node so the node is always reachable on the ring, even
  when the scaled count would round down to zero.
  """
  @spec calc_virtual_node_count(t(), ExRingRing.Domain.Entities.Node.t()) :: non_neg_integer()
  def calc_virtual_node_count(%__MODULE__{} = config, node) do
    calc_virtual_node_count(
      config.virtual_node_count,
      ExRingRing.Domain.Entities.Node.get_weight(node)
    )
  end

  @spec calc_virtual_node_count(pos_integer(), number()) :: non_neg_integer()
  def calc_virtual_node_count(base_count, weight) when is_number(weight) and weight > 0 do
    max(1, round(base_count * weight))
  end

  def calc_virtual_node_count(_base_count, _weight), do: 0

  defp resolve_algorithm(opts) do
    case Keyword.fetch(opts, :hash_algorithm) do
      {:ok, algo} -> algo
      :error -> Keyword.get(opts, :algorithm, @default_algorithm)
    end
  end

  defp validate_algorithm!(algo) do
    unless HashAlgorithms.supported?(algo) do
      raise ArgumentError,
            "Unsupported algorithm: #{algo}. Supported: #{inspect(HashAlgorithms.supported_algorithms())}"
    end
  end

  defp validate_positive_integer!(value, name) do
    unless is_integer(value) and value > 0 do
      raise ArgumentError, "#{name} must be a positive integer, got: #{inspect(value)}"
    end
  end
end
