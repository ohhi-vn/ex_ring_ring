defmodule ExRingRing.RingServer do
  @moduledoc """
  A supervised process holding an immutable hash ring.

  Provides serialized mutations, concurrent reads, optional health checks
  that remove unhealthy nodes, and a restart-friendly state.

  ## Examples

      iex> ring = ExRingRing.make_from_keys([:a, :b])
      iex> {:ok, server} = ExRingRing.RingServer.start_link(ring)
      iex> match?({:ok, %ExRingRing.Domain.Entities.Node{}}, ExRingRing.RingServer.find_node(server, "item"))
      true
      iex> GenServer.stop(server)
      :ok
  """

  use GenServer

  alias ExRingRing.Domain.Entities.Node
  alias ExRingRing.Persistence.File, as: RingFile

  @default_health_interval 5_000

  # Client API

  def start_link(ring, opts \\ []) do
    name = Keyword.get(opts, :name)
    GenServer.start_link(__MODULE__, {ring, opts}, name: name)
  end

  def child_spec({ring, opts}) do
    %{
      id: __MODULE__,
      start: {__MODULE__, :start_link, [ring, opts]},
      type: :worker,
      restart: :permanent
    }
  end

  def child_spec(ring) when not is_tuple(ring) do
    child_spec({ring, []})
  end

  def get_ring(server), do: GenServer.call(server, :get_ring)
  def get_nodes(server), do: GenServer.call(server, :get_nodes)
  def find_node(server, item), do: GenServer.call(server, {:find_node, item})

  def collect_nodes(server, item, count),
    do: GenServer.call(server, {:collect_nodes, item, count})

  def add_node(server, node), do: GenServer.call(server, {:add_node, node})
  def add_nodes(server, nodes), do: GenServer.call(server, {:add_nodes, nodes})
  def remove_node(server, key), do: GenServer.call(server, {:remove_node, key})
  def remove_nodes(server, keys), do: GenServer.call(server, {:remove_nodes, keys})

  @doc "Saves the current ring to the configured persist path."
  def save(server), do: GenServer.call(server, :save)

  @doc "Loads a ring from `path` and replaces the current ring."
  def load(server, path), do: GenServer.call(server, {:load, path})

  # Server callbacks

  @impl true
  def init({ring, opts}) do
    health_check = Keyword.get(opts, :health_check)
    health_interval = Keyword.get(opts, :health_interval, @default_health_interval)
    on_remove = Keyword.get(opts, :on_remove)
    persist_path = Keyword.get(opts, :persist_path)
    persist_async = Keyword.get(opts, :persist_async, false)

    ring = load_initial_ring(ring, persist_path)

    state = %{
      ring: ring,
      health_check: health_check,
      health_interval: health_interval,
      on_remove: on_remove,
      persist_path: persist_path,
      persist_async: persist_async,
      timer: nil
    }

    state = schedule_health(state)
    {:ok, state}
  end

  @impl true
  def handle_call(:get_ring, _from, state) do
    {:reply, state.ring, state}
  end

  def handle_call(:get_nodes, _from, state) do
    {:reply, ExRingRing.get_nodes(state.ring), state}
  end

  def handle_call({:find_node, item}, _from, state) do
    {:reply, ExRingRing.find_node(state.ring, item), state}
  end

  def handle_call({:collect_nodes, item, count}, _from, state) do
    {:reply, ExRingRing.collect_nodes(state.ring, item, count), state}
  end

  def handle_call({:add_node, node}, _from, state) do
    new_ring = ExRingRing.add_node(state.ring, node)
    {:reply, new_ring, persist(new_ring, state)}
  end

  def handle_call({:add_nodes, nodes}, _from, state) do
    new_ring = ExRingRing.add_nodes(state.ring, nodes)
    {:reply, new_ring, persist(new_ring, state)}
  end

  def handle_call({:remove_node, key}, _from, state) do
    new_ring = ExRingRing.remove_node(state.ring, key)
    {:reply, new_ring, persist(new_ring, state)}
  end

  def handle_call({:remove_nodes, keys}, _from, state) do
    new_ring = ExRingRing.remove_nodes(state.ring, keys)
    {:reply, new_ring, persist(new_ring, state)}
  end

  def handle_call(:save, _from, state) do
    reply =
      case state.persist_path do
        nil -> {:error, :no_persist_path}
        path -> RingFile.save(state.ring, path)
      end

    {:reply, reply, state}
  end

  def handle_call({:load, path}, _from, state) do
    case RingFile.load(path) do
      {:ok, ring} ->
        {:reply, {:ok, ring}, persist(ring, %{state | ring: ring})}

      {:error, _} = error ->
        {:reply, error, state}
    end
  end

  @impl true
  def handle_info(:health_check, state) do
    state = run_health_checks(state)
    state = schedule_health(state)
    {:noreply, state}
  end

  def handle_info(_msg, state) do
    {:noreply, state}
  end

  @impl true
  def terminate(_reason, state) do
    _ = if state.timer, do: Process.cancel_timer(state.timer)
    :ok
  end

  # Health checks

  defp schedule_health(%{health_check: nil} = state), do: state

  defp schedule_health(state) do
    timer = Process.send_after(self(), :health_check, state.health_interval)
    %{state | timer: timer}
  end

  defp run_health_checks(%{health_check: nil} = state), do: state

  defp run_health_checks(state) do
    check = state.health_check
    ring = state.ring
    nodes = ExRingRing.get_nodes(ring)

    unhealthy =
      Enum.filter(nodes, fn node ->
        try do
          check.(node) != :ok
        rescue
          _ -> true
        end
      end)

    if unhealthy == [] do
      state
    else
      keys = Enum.map(unhealthy, &Node.get_key/1)
      new_ring = ExRingRing.remove_nodes(ring, keys)

      if state.on_remove do
        Enum.each(unhealthy, fn node -> state.on_remove.(node) end)
      end

      persist(new_ring, %{state | ring: new_ring})
    end
  end

  # Persistence helpers

  defp load_initial_ring(ring, nil), do: ring

  defp load_initial_ring(ring, path) do
    case RingFile.load(path) do
      {:ok, loaded} -> loaded
      {:error, _} -> ring
    end
  end

  defp persist(ring, %{persist_path: nil} = state), do: %{state | ring: ring}

  defp persist(ring, %{persist_async: true} = state) do
    path = state.persist_path
    _task = Task.start(fn -> RingFile.save(ring, path) end)
    %{state | ring: ring}
  end

  defp persist(ring, state) do
    _ = RingFile.save(ring, state.persist_path)
    %{state | ring: ring}
  end
end
