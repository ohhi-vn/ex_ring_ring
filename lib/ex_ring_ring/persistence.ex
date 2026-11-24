defmodule ExRingRing.Persistence do
  @moduledoc """
  Public facade for ring persistence.

  Provides codec helpers, file-backed save/load, and a shortcut for starting
  an ETS-backed store. All operations are opt-in and side-effect free unless
  explicitly called.

  ## Examples

      iex> ring = ExRingRing.make_from_keys([:a, :b, :c])
      iex> ring |> ExRingRing.Persistence.encode() |> ExRingRing.Persistence.decode!() == ring
      true
  """

  alias ExRingRing.Persistence.{Codec, EtsStore, File}
  alias ExRingRing.Domain.Entities.Ring

  @doc "Encodes a ring into a binary."
  @spec encode(Ring.t(), keyword()) :: binary()
  defdelegate encode(ring, opts \\ []), to: Codec

  @doc "Decodes a binary produced by `encode/2`."
  @spec decode(binary()) :: {:ok, Ring.t()} | {:error, term()}
  defdelegate decode(binary), to: Codec

  @doc "Decodes a binary, raising on failure."
  @spec decode!(binary()) :: Ring.t()
  defdelegate decode!(binary), to: Codec

  @doc "Saves a ring to a file path."
  @dialyzer {:nowarn_function, save: 3}
  @spec save(Ring.t(), Path.t(), keyword()) :: :ok | {:error, term()}
  defdelegate save(ring, path, opts \\ []), to: File

  @doc "Saves a ring to a file path, raising on failure."
  @spec save!(Ring.t(), Path.t(), keyword()) :: :ok
  defdelegate save!(ring, path, opts \\ []), to: File

  @doc "Loads a ring from a file path."
  @spec load(Path.t(), keyword()) :: {:ok, Ring.t()} | {:error, term()}
  defdelegate load(path, opts \\ []), to: File

  @doc "Loads a ring from a file path, raising on failure."
  @spec load!(Path.t(), keyword()) :: Ring.t()
  defdelegate load!(path, opts \\ []), to: File

  @doc "Starts an ETS-backed store."
  @spec ets_store(keyword()) :: GenServer.on_start()
  defdelegate ets_store(opts \\ []), to: EtsStore, as: :start_link
end
