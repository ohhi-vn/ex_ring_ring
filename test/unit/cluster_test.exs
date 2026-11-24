defmodule ExRingRing.ClusterTest do
  use ExUnit.Case, async: true

  alias ExRingRing.Domain.Entities.Node

  test "single-node mode starts and members empty" do
    {:ok, pid} = ExRingRing.Cluster.start_link([])
    assert ExRingRing.Cluster.members(pid) == %{}
  end

  test "manual join and leave" do
    ring = ExRingRing.make_from_keys([:a])
    {:ok, rs} = ExRingRing.RingServer.start_link(ring)
    {:ok, pid} = ExRingRing.Cluster.start_link(ring_server: rs)

    nodes = [Node.make(:b, :b)]
    assert :ok = ExRingRing.Cluster.join(pid, :remote@host, nodes)
    assert Map.has_key?(ExRingRing.Cluster.members(pid), :remote@host)
    assert length(ExRingRing.RingServer.get_nodes(rs)) == 2

    assert :ok = ExRingRing.Cluster.leave(pid, :remote@host)
    refute Map.has_key?(ExRingRing.Cluster.members(pid), :remote@host)
    assert length(ExRingRing.RingServer.get_nodes(rs)) == 1
  end

  test "subscribe receives join notification" do
    {:ok, pid} = ExRingRing.Cluster.start_link([])
    :ok = ExRingRing.Cluster.subscribe(pid)
    nodes = [Node.make(:c, :c)]
    :ok = ExRingRing.Cluster.join(pid, :n1, nodes)
    assert_receive {:cluster, :node_joined, :n1, [:c]}, 1000
  end

  test "child_spec" do
    spec = ExRingRing.Cluster.child_spec([])
    assert spec.type == :worker
  end
end

defmodule ExRingRing.ClusterLoadTest do
  use ExUnit.Case, async: true

  alias ExRingRing.Domain.Entities.Node

  test "join/leave many nodes under load" do
    ring = ExRingRing.make_from_keys([:a])
    {:ok, rs} = ExRingRing.RingServer.start_link(ring)
    {:ok, pid} = ExRingRing.Cluster.start_link(ring_server: rs)

    for i <- 1..50 do
      nodes = [Node.make(:"n#{i}", :"n#{i}")]
      :ok = ExRingRing.Cluster.join(pid, :"node#{i}@host", nodes)
    end

    assert map_size(ExRingRing.Cluster.members(pid)) == 50
    assert length(ExRingRing.RingServer.get_nodes(rs)) == 51

    for i <- 1..50 do
      :ok = ExRingRing.Cluster.leave(pid, :"node#{i}@host")
    end

    assert ExRingRing.Cluster.members(pid) == %{}
    assert length(ExRingRing.RingServer.get_nodes(rs)) == 1
  end
end

defmodule ExRingRing.ClusterCoverageTest do
  use ExUnit.Case, async: false

  alias ExRingRing.Domain.Entities.Node

  test "nodeup with on_join adds nodes" do
    ring = ExRingRing.make_from_keys([:a])
    {:ok, rs} = ExRingRing.RingServer.start_link(ring)

    {:ok, pid} =
      ExRingRing.Cluster.start_link(
        ring_server: rs,
        on_join: fn _node -> [Node.make(:remote, :remote)] end
      )

    send(pid, {:nodeup, :remote@host})
    Process.sleep(50)
    assert Map.has_key?(ExRingRing.Cluster.members(pid), :remote@host)
    assert length(ExRingRing.RingServer.get_nodes(rs)) == 2
    GenServer.stop(pid)
  end

  test "nodeup without on_join records empty" do
    {:ok, pid} = ExRingRing.Cluster.start_link([])
    send(pid, {:nodeup, :remote@host})
    Process.sleep(50)
    assert Process.alive?(pid)
    GenServer.stop(pid)
  end

  test "nodedown removes nodes and calls on_leave" do
    parent = self()
    ring = ExRingRing.make_from_keys([:a])
    {:ok, rs} = ExRingRing.RingServer.start_link(ring)

    {:ok, pid} =
      ExRingRing.Cluster.start_link(
        ring_server: rs,
        on_leave: fn node, keys -> send(parent, {:left, node, keys}) end
      )

    ExRingRing.Cluster.join(pid, :remote@host, [Node.make(:remote, :remote)])
    send(pid, {:nodedown, :remote@host})
    assert_receive {:left, :remote@host, [:remote]}, 1000
    Process.sleep(50)
    refute Map.has_key?(ExRingRing.Cluster.members(pid), :remote@host)
    GenServer.stop(pid)
  end

  test "handle_info unknown message" do
    {:ok, pid} = ExRingRing.Cluster.start_link([])
    send(pid, :some_unknown_message)
    Process.sleep(20)
    assert Process.alive?(pid)
    GenServer.stop(pid)
  end

  test "terminate stops monitoring" do
    {:ok, pid} = ExRingRing.Cluster.start_link([])
    GenServer.stop(pid)
    refute Process.alive?(pid)
  end

  test "start_link with name" do
    {:ok, pid} = ExRingRing.Cluster.start_link(name: :cluster_cov)
    assert Process.alive?(pid)
    GenServer.stop(pid)
  end
end
