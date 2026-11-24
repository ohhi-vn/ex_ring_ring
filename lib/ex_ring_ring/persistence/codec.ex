defmodule ExRingRing.Persistence.Codec do
  @moduledoc """
  Encodes and decodes `ExRingRing.Domain.Entities.Ring` values to/from binary.

  The current format (version 2) stores only the implementation module,
  configuration, and nodes; the derived ring state is rebuilt on decode.
  Version 1 envelopes containing the full ring can still be decoded.

  Decoding uses `:safe` mode to avoid creating new atoms from untrusted input.

  ## Examples

      iex> ring = ExRingRing.make_from_keys([:a, :b])
      iex> binary = ExRingRing.Persistence.Codec.encode(ring)
      iex> {:ok, decoded} = ExRingRing.Persistence.Codec.decode(binary)
      iex> decoded == ring
      true
  """

  alias ExRingRing.Domain.Entities.{Node, Ring}
  alias ExRingRing.Domain.ValueObjects.HashConfig

  @version 2
  @legacy_version 1
  @envelope_tag :ex_ring_ring

  @doc """
  Encodes a ring into a binary.

  Raises `ArgumentError` if the argument is not a valid ring.

  ## Options

  - `:compress` — compress the payload with `:erlang.term_to_binary` (default: `false`)

  ## Examples

      iex> ring = ExRingRing.make_from_keys([:a, :b])
      iex> binary = ExRingRing.Persistence.Codec.encode(ring, compress: true)
      iex> ExRingRing.Persistence.Codec.decode!(binary) == ring
      true
  """
  @spec encode(Ring.t(), keyword()) :: binary()
  def encode(ring, opts \\ []) do
    unless ExRingRing.is_ring(ring) do
      raise ArgumentError, "expected a valid ring, got: #{inspect(ring)}"
    end

    payload =
      {@envelope_tag, @version, Ring.get_implementation(ring), Ring.get_config(ring),
       ExRingRing.get_nodes(ring)}

    compress = Keyword.get(opts, :compress, false)
    topts = if compress, do: [:compressed], else: []

    :erlang.term_to_binary(payload, topts)
  end

  @doc """
  Decodes a binary produced by `encode/2`.

  Returns `{:ok, ring}` on success or `{:error, reason}` on failure. Never
  raises for malformed input.
  """
  @spec decode(binary()) :: {:ok, Ring.t()} | {:error, term()}
  def decode(binary) when is_binary(binary) do
    try do
      case :erlang.binary_to_term(binary, [:safe]) do
        {@envelope_tag, @version, impl, config, nodes} ->
          rebuild(impl, config, nodes)

        {@envelope_tag, @legacy_version, ring} ->
          if ExRingRing.is_ring(ring), do: {:ok, ring}, else: {:error, :invalid_ring}

        {@envelope_tag, version, _} when is_integer(version) ->
          {:error, {:unsupported_version, version}}

        {@envelope_tag, version, _, _, _} when is_integer(version) ->
          {:error, {:unsupported_version, version}}

        _ ->
          {:error, :invalid_format}
      end
    rescue
      _ -> {:error, :decode_failed}
    end
  end

  def decode(other) do
    {:error, {:invalid_input, other}}
  end

  @doc """
  Decodes a binary, raising on failure.
  """
  @spec decode!(binary()) :: Ring.t()
  def decode!(binary) do
    case decode(binary) do
      {:ok, ring} -> ring
      {:error, reason} -> raise ArgumentError, "failed to decode ring: #{inspect(reason)}"
    end
  end

  defp rebuild(impl, %HashConfig{} = config, nodes)
       when is_atom(impl) and is_list(nodes) do
    if function_exported?(impl, :make, 2) and Enum.all?(nodes, &Node.is_node/1) do
      state = impl.make(nodes, config)
      {:ok, Ring.new(impl, state, config)}
    else
      {:error, :invalid_ring}
    end
  end

  defp rebuild(_impl, _config, _nodes), do: {:error, :invalid_ring}
end
