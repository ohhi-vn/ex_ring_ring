defmodule ExRingRing.Persistence.File do
  @moduledoc """
  Persists rings to the filesystem using atomic writes.

  ## Examples

      iex> ring = ExRingRing.make_from_keys([:a, :b])
      iex> path = Path.join(System.tmp_dir!(), "exrr_doctest_#{:erlang.unique_integer([:positive])}.er")
      iex> :ok = ExRingRing.Persistence.File.save(ring, path)
      iex> {:ok, loaded} = ExRingRing.Persistence.File.load(path)
      iex> loaded == ring
      true
  """

  alias ExRingRing.Persistence.Codec
  alias ExRingRing.Telemetry

  @behaviour ExRingRing.Persistence.Store

  @doc """
  Saves a ring to `path`. Creates parent directories as needed.

  Returns `:ok` or `{:error, reason}`.
  """
  @spec save(ExRingRing.Domain.Entities.Ring.t(), Path.t(), keyword()) ::
          :ok | {:error, term()}
  def save(ring, path, opts \\ []) do
    with :ok <- validate_path(path),
         binary <- Codec.encode(ring, opts),
         :ok <- write_atomic(path, binary) do
      Telemetry.emit([:ex_ring_ring, :persist, :save], %{byte_size: byte_size(binary)}, %{
        backend: :file,
        path: path
      })

      :ok
    else
      {:error, _} = err -> err
    end
  rescue
    e -> {:error, {:exception, e}}
  end

  @doc """
  Loads a ring from `path`.
  """
  @spec load(Path.t(), keyword()) :: {:ok, ExRingRing.Domain.Entities.Ring.t()} | {:error, term()}
  def load(path, _opts \\ []) do
    case File.read(path) do
      {:ok, binary} ->
        case Codec.decode(binary) do
          {:ok, ring} ->
            Telemetry.emit([:ex_ring_ring, :persist, :load], %{byte_size: byte_size(binary)}, %{
              backend: :file,
              path: path
            })

            {:ok, ring}

          error ->
            error
        end

      {:error, reason} ->
        {:error, {:file_read, reason, path}}
    end
  end

  @doc """
  Bang variant of `save/3`.
  """
  @spec save!(ExRingRing.Domain.Entities.Ring.t(), Path.t(), keyword()) :: :ok
  def save!(ring, path, opts \\ []) do
    case save(ring, path, opts) do
      :ok ->
        :ok

      {:error, reason} ->
        raise ArgumentError, "failed to save ring to #{path}: #{inspect(reason)}"
    end
  end

  @doc """
  Bang variant of `load/2`.
  """
  @spec load!(Path.t(), keyword()) :: ExRingRing.Domain.Entities.Ring.t()
  def load!(path, opts \\ []) do
    case load(path, opts) do
      {:ok, ring} ->
        ring

      {:error, reason} ->
        raise ArgumentError, "failed to load ring from #{path}: #{inspect(reason)}"
    end
  end

  # ---------- internals ----------

  defp validate_path(path) when is_binary(path) and byte_size(path) > 0, do: :ok
  defp validate_path(path), do: {:error, {:invalid_path, path}}

  defp write_atomic(path, binary) do
    dir = Path.dirname(path)

    case File.mkdir_p(dir) do
      :ok ->
        tmp = path <> ".tmp.#{:erlang.unique_integer([:positive])}"

        case File.write(tmp, binary) do
          :ok ->
            case File.rename(tmp, path) do
              :ok ->
                :ok

              {:error, reason} ->
                _ = File.rm(tmp)
                {:error, {:rename_failed, reason}}
            end

          {:error, reason} ->
            _ = File.rm(tmp)
            {:error, {:write_failed, reason}}
        end

      {:error, reason} ->
        {:error, {:mkdir_failed, reason}}
    end
  end
end
