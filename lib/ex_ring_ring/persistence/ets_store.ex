defmodule ExRingRing.Persistence.EtsStore do
  @moduledoc """
  A GenServer-owned ETS table holding the current ring.

  Reads go directly to the public ETS table (lock-free); mutations are
  serialized through the GenServer and then written to the table.

  ## Examples

      iex> ring = ExRingRing.make_from_keys([:a, :b])
      iex> {:ok, store} = ExRingRing.Persistence.EtsStore.start_link(ring: ring)
      iex> table = ExRingRing.Persistence.EtsStore.table(store)
      iex> {:ok, ^ring} = ExRingRing.Persistence.EtsStore.get_ring(table)
      iex> GenServer.stop(store)
      :ok
  """

  use GenServer

  alias ExRingRing.Domain.Entities.{Node, Ring}
  alias ExRingRing.Persistence.Ets

  # Client API

  @doc """
  Starts an ETS store. Options:

  - `:name` — GenServer name (also used as the table name when `:table` is absent)
  - `:table` — ETS table name (generated when absent)
  - `:ring` — initial ring
  """
  def start_link(opts \\ []) do
    name = Keyword.get(opts, :name)
    table = Keyword.get(opts, :table) || name || default_table_name()
    ring = Keyword.get(opts, :ring)
    GenServer.start_link(__MODULE__, {table, ring}, name: name)
  end

  @doc "Returns the ETS table name for the store."
  @spec table(GenServer.server()) :: atom()
  def table(server), do: GenServer.call(server, :table)

  @doc """
  Reads the current ring. Accepts either the table name (atom) or the server.
  """
  @spec get_ring(atom() | GenServer.server()) :: {:ok, Ring.t()} | {:error, term()}
  def get_ring(table) when is_atom(table), do: Ets.get_ring(table)

  def get_ring(server) do
    server
    |> table()
    |> Ets.get_ring()
  end

  @doc "Returns all nodes in the stored ring."
  def get_nodes(table_or_server) do
    with {:ok, ring} <- get_ring(table_or_server) do
      {:ok, ExRingRing.get_nodes(ring)}
    end
  end

  @doc "Returns the node count of the stored ring."
  def get_node_count(table_or_server) do
    with {:ok, ring} <- get_ring(table_or_server) do
      {:ok, ExRingRing.get_node_count(ring)}
    end
  end

  @doc "Finds the node responsible for an item in the stored ring."
  def find_node(table_or_server, item) do
    with {:ok, ring} <- get_ring(table_or_server) do
      ExRingRing.find_node(ring, item)
    end
  end

  @doc "Collects up to N nodes for an item in the stored ring."
  def collect_nodes(table_or_server, item, count) do
    with {:ok, ring} <- get_ring(table_or_server) do
      ExRingRing.collect_nodes(ring, item, count)
    end
  end

  @doc "Replaces the stored ring."
  @spec put_ring(GenServer.server(), Ring.t()) :: :ok
  def put_ring(server, ring), do: GenServer.call(server, {:put_ring, ring})

  @doc "Adds a node to the stored ring."
  def add_node(server, %Node{} = node), do: GenServer.call(server, {:add_nodes, [node]})

  @doc "Adds nodes to the stored ring."
  def add_nodes(server, nodes) when is_list(nodes),
    do: GenServer.call(server, {:add_nodes, nodes})

  @doc "Removes a node from the stored ring."
  def remove_node(server, key), do: GenServer.call(server, {:remove_nodes, [key]})

  @doc "Removes nodes from the stored ring."
  def remove_nodes(server, keys) when is_list(keys),
    do: GenServer.call(server, {:remove_nodes, keys})

  # Server callbacks

  @impl true
  def init({table, ring}) do
    case Ets.create_table(table, ring) do
      {:ok, table} -> {:ok, %{table: table}}
      {:error, reason} -> {:stop, reason}
    end
  end

  @impl true
  def handle_call(:table, _from, state) do
    {:reply, state.table, state}
  end

  def handle_call({:put_ring, ring}, _from, state) do
    Ets.put_ring(state.table, ring)
    {:reply, :ok, state}
  end

  def handle_call({:add_nodes, nodes}, _from, state) do
    {:ok, ring} = Ets.get_ring(state.table)
    new_ring = ExRingRing.add_nodes(ring, nodes)
    Ets.put_ring(state.table, new_ring)
    {:reply, new_ring, state}
  end

  def handle_call({:remove_nodes, keys}, _from, state) do
    {:ok, ring} = Ets.get_ring(state.table)
    new_ring = ExRingRing.remove_nodes(ring, keys)
    Ets.put_ring(state.table, new_ring)
    {:reply, new_ring, state}
  end

  @impl true
  def terminate(_reason, state) do
    Ets.delete_table(state.table)
    :ok
  end

  defp default_table_name do
    :"exrr_ets_#{:erlang.unique_integer([:positive])}"
  end
end
