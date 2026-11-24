defmodule ExRingRing.Persistence.Ets do
  @moduledoc """
  Low-level helpers for the ETS-backed ring table.

  The table is a public named table holding a single `{:ring, ring}` row so any
  process can read the ring with `:ets.lookup_element/3` without a GenServer hop.
  """

  alias ExRingRing.Domain.Entities.Ring

  @ring_key :ring

  @doc """
  Creates a named public table and stores `ring` (when provided).

  Returns `{:ok, table}` or `{:error, reason}`.
  """
  @spec create_table(atom(), Ring.t() | nil) :: {:ok, atom()} | {:error, term()}
  def create_table(table, ring \\ nil) when is_atom(table) do
    if :ets.whereis(table) != :undefined do
      {:error, {:already_exists, table}}
    else
      _tid = :ets.new(table, [:set, :public, :named_table, read_concurrency: true])
      put_ring(table, ring)
      {:ok, table}
    end
  rescue
    e -> {:error, {:create_failed, e}}
  end

  @doc """
  Replaces the stored ring. `nil` removes the row.
  """
  @spec put_ring(atom(), Ring.t() | nil) :: :ok
  def put_ring(table, nil) do
    :ets.delete(table, @ring_key)
    :ok
  end

  def put_ring(table, ring) do
    :ets.insert(table, {@ring_key, ring})
    :ok
  end

  @doc """
  Returns `{:ok, ring}` or `{:error, :not_found}` / `{:error, :no_table}`.
  """
  @spec get_ring(atom()) :: {:ok, Ring.t()} | {:error, term()}
  def get_ring(table) do
    case :ets.whereis(table) do
      :undefined ->
        {:error, :no_table}

      _tid ->
        try do
          {:ok, :ets.lookup_element(table, @ring_key, 2)}
        rescue
          ArgumentError -> {:error, :not_found}
        end
    end
  end

  @doc """
  Deletes the table. Returns `:ok`.
  """
  @spec delete_table(atom()) :: :ok
  def delete_table(table) do
    if :ets.whereis(table) != :undefined, do: :ets.delete(table)
    :ok
  end
end
