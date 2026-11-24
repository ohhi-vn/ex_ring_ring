defmodule ExRingRing.RingServerTest do
  use ExUnit.Case, async: true

  alias ExRingRing.Domain.Entities.Node

  test "start and find" do
    ring = ExRingRing.make_from_keys([:a, :b, :c])
    {:ok, pid} = ExRingRing.RingServer.start_link(ring)
    assert {:ok, %Node{}} = ExRingRing.RingServer.find_node(pid, "item")
    assert ExRingRing.RingServer.get_ring(pid) == ring
  end

  test "add/remove via server" do
    ring = ExRingRing.make_from_keys([:a])
    {:ok, pid} = ExRingRing.RingServer.start_link(ring)
    ExRingRing.RingServer.add_node(pid, Node.make(:b))
    assert ExRingRing.RingServer.get_nodes(pid) |> length() == 2
    ExRingRing.RingServer.remove_node(pid, :a)
    assert ExRingRing.RingServer.get_nodes(pid) |> length() == 1
  end

  test "health check removes unhealthy node" do
    nodes = [Node.make(:a, :a), Node.make(:b, :b)]
    ring = ExRingRing.make(nodes)
    parent = self()

    {:ok, pid} =
      ExRingRing.RingServer.start_link(ring,
        health_check: fn node -> if node.key == :a, do: :unhealthy, else: :ok end,
        health_interval: 50,
        on_remove: fn node -> send(parent, {:removed, node.key}) end
      )

    assert_receive {:removed, :a}, 500
    keys = ExRingRing.RingServer.get_nodes(pid) |> Enum.map(& &1.key)
    assert keys == [:b]
  end

  test "child_spec" do
    ring = ExRingRing.make_from_keys([:a])
    spec = ExRingRing.RingServer.child_spec(ring)
    assert spec.type == :worker
    assert spec.restart == :permanent
  end
end

defmodule ExRingRing.RingServerSupervisorTest do
  use ExUnit.Case, async: true

  alias ExRingRing.Domain.Entities.Node

  test "supervisor restarts crashed server" do
    ring = ExRingRing.make_from_keys([:a, :b])
    children = [{ExRingRing.RingServer, ring}]
    {:ok, sup} = Supervisor.start_link(children, strategy: :one_for_one)

    [pid] = Supervisor.which_children(sup) |> Enum.map(fn {_, p, _, _} -> p end)
    assert Process.alive?(pid)

    Process.exit(pid, :kill)
    Process.sleep(50)

    [new_pid] = Supervisor.which_children(sup) |> Enum.map(fn {_, p, _, _} -> p end)
    assert new_pid != pid
    assert Process.alive?(new_pid)
    Supervisor.stop(sup)
  end
end

defmodule ExRingRing.RingServerCoverageTest do
  use ExUnit.Case, async: true

  alias ExRingRing.Domain.Entities.Node

  test "collect_nodes via server" do
    ring = ExRingRing.make_from_keys([:a, :b, :c])
    {:ok, pid} = ExRingRing.RingServer.start_link(ring)
    res = ExRingRing.RingServer.collect_nodes(pid, "item", 2)
    assert length(res) == 2
    GenServer.stop(pid)
  end

  test "add_nodes and remove_nodes via server" do
    ring = ExRingRing.make_from_keys([:a])
    {:ok, pid} = ExRingRing.RingServer.start_link(ring)
    ExRingRing.RingServer.add_nodes(pid, [Node.make(:b), Node.make(:c)])
    assert length(ExRingRing.RingServer.get_nodes(pid)) == 3
    ExRingRing.RingServer.remove_nodes(pid, [:b, :c])
    assert length(ExRingRing.RingServer.get_nodes(pid)) == 1
    GenServer.stop(pid)
  end

  test "handle_info unknown message" do
    ring = ExRingRing.make_from_keys([:a])
    {:ok, pid} = ExRingRing.RingServer.start_link(ring)
    send(pid, :unknown_msg)
    Process.sleep(20)
    assert Process.alive?(pid)
    GenServer.stop(pid)
  end

  test "terminate cancels timer" do
    ring = ExRingRing.make_from_keys([:a])

    {:ok, pid} =
      ExRingRing.RingServer.start_link(ring,
        health_check: fn _ -> :ok end,
        health_interval: 10_000
      )

    GenServer.stop(pid)
    refute Process.alive?(pid)
  end

  test "health check exception marks unhealthy" do
    parent = self()
    ring = ExRingRing.make_from_keys([:a, :b])

    {:ok, pid} =
      ExRingRing.RingServer.start_link(ring,
        health_check: fn node -> if node.key == :a, do: raise("boom"), else: :ok end,
        health_interval: 30,
        on_remove: fn node -> send(parent, {:removed, node.key}) end
      )

    assert_receive {:removed, :a}, 500
    GenServer.stop(pid)
  end
end
