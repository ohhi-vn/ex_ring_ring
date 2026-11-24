defmodule ExRingRing.Cluster do
  @moduledoc """
  Cluster membership management for ExRingRing.

  Monitors BEAM node connections, propagates membership changes, and
  reconciles the ring on topology changes. Works in single-node mode
  when no peers are connected.
  """

  use GenServer

  alias ExRingRing.Domain.Entities.Node

  @pg_scope :ex_ring_ring_cluster
  @pg_group :members

  # Client API

  def start_link(opts \\ []) do
    GenServer.start_link(__MODULE__, opts, name: Keyword.get(opts, :name))
  end

  def child_spec(opts) do
    %{
      id: __MODULE__,
      start: {__MODULE__, :start_link, [opts]},
      type: :worker,
      restart: :permanent
    }
  end

  def join(server, beam_node, nodes) when is_list(nodes) do
    GenServer.call(server, {:join, beam_node, nodes})
  end

  def leave(server, beam_node) do
    GenServer.call(server, {:leave, beam_node})
  end

  def members(server) do
    GenServer.call(server, :members)
  end

  def subscribe(server) do
    GenServer.call(server, {:subscribe, self()})
  end

  # Server callbacks

  @impl true
  def init(opts) do
    _ = :net_kernel.monitor_nodes(true)
    _ = ensure_pg_scope()
    _ = :pg.join(@pg_scope, @pg_group, self())

    ring_server = Keyword.get(opts, :ring_server)
    on_join = Keyword.get(opts, :on_join)
    on_leave = Keyword.get(opts, :on_leave)

    state = %{
      ring_server: ring_server,
      on_join: on_join,
      on_leave: on_leave,
      # beam_node => [node keys]
      members: %{},
      subscribers: []
    }

    {:ok, state}
  end

  @impl true
  def handle_call({:join, beam_node, nodes}, _from, state) do
    keys = Enum.map(nodes, &Node.get_key/1)

    # add to ring server if present
    if state.ring_server do
      ExRingRing.RingServer.add_nodes(state.ring_server, nodes)
    end

    new_members = Map.put(state.members, beam_node, keys)
    state = %{state | members: new_members}
    broadcast(state, {:cluster, :node_joined, beam_node, keys})
    notify_subscribers(state, {:cluster, :node_joined, beam_node, keys})
    {:reply, :ok, state}
  end

  def handle_call({:leave, beam_node}, _from, state) do
    keys = Map.get(state.members, beam_node, [])

    if state.ring_server != nil and keys != [] do
      ExRingRing.RingServer.remove_nodes(state.ring_server, keys)
    end

    if state.on_leave, do: state.on_leave.(beam_node, keys)

    new_members = Map.delete(state.members, beam_node)
    state = %{state | members: new_members}
    broadcast(state, {:cluster, :node_left, beam_node, keys})
    notify_subscribers(state, {:cluster, :node_left, beam_node, keys})
    {:reply, :ok, state}
  end

  def handle_call(:members, _from, state) do
    {:reply, state.members, state}
  end

  def handle_call({:subscribe, pid}, _from, state) do
    {:reply, :ok, %{state | subscribers: [pid | state.subscribers]}}
  end

  @impl true
  def handle_info({:nodeup, beam_node}, state) do
    # attempt to fetch nodes via on_join callback or rpc
    nodes =
      cond do
        is_function(state.on_join, 1) ->
          try do
            state.on_join.(beam_node)
          rescue
            _ -> []
          end

        true ->
          []
      end

    if nodes != [] do
      keys = Enum.map(nodes, &Node.get_key/1)
      if state.ring_server != nil, do: ExRingRing.RingServer.add_nodes(state.ring_server, nodes)
      new_members = Map.put(state.members, beam_node, keys)
      state = %{state | members: new_members}
      broadcast(state, {:cluster, :node_joined, beam_node, keys})
      notify_subscribers(state, {:cluster, :node_joined, beam_node, keys})
      {:noreply, state}
    else
      # record empty membership but notify
      broadcast(state, {:cluster, :node_joined, beam_node, []})
      notify_subscribers(state, {:cluster, :node_joined, beam_node, []})
      {:noreply, state}
    end
  end

  def handle_info({:nodedown, beam_node}, state) do
    keys = Map.get(state.members, beam_node, [])

    if state.ring_server != nil and keys != [] do
      ExRingRing.RingServer.remove_nodes(state.ring_server, keys)
    end

    if state.on_leave, do: state.on_leave.(beam_node, keys)

    new_members = Map.delete(state.members, beam_node)
    state = %{state | members: new_members}
    broadcast(state, {:cluster, :node_left, beam_node, keys})
    notify_subscribers(state, {:cluster, :node_left, beam_node, keys})
    {:noreply, state}
  end

  def handle_info(_msg, state) do
    {:noreply, state}
  end

  @impl true
  def terminate(_reason, _state) do
    _ = :net_kernel.monitor_nodes(false)
    :ok
  end

  # Helpers

  defp ensure_pg_scope do
    case :pg.start(@pg_scope) do
      {:ok, _} ->
        :ok

      {:error, {:already_started, _}} ->
        :ok

      _ ->
        case :pg.start_link(@pg_scope) do
          {:ok, _} -> :ok
          {:error, {:already_started, _}} -> :ok
          _ -> :ok
        end
    end
  rescue
    _ -> :ok
  end

  defp broadcast(_state, msg) do
    members = :pg.get_members(@pg_scope, @pg_group)

    Enum.each(members, fn pid ->
      if pid != self() do
        send(pid, msg)
      end
    end)

    :ok
  rescue
    _ -> :ok
  end

  defp notify_subscribers(state, msg) do
    Enum.each(state.subscribers, fn pid ->
      send(pid, msg)
    end)

    :ok
  end
end
