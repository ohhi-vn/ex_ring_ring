defmodule ExRingRing.ClusterCoverageExtraTest do
  use ExUnit.Case, async: false

  test "start_link with no arguments" do
    {:ok, pid} = ExRingRing.Cluster.start_link()
    assert is_pid(pid)
    GenServer.stop(pid)
  end

  test "raising on_join callback yields empty membership" do
    parent = self()

    {:ok, pid} =
      ExRingRing.Cluster.start_link(
        on_join: fn _node ->
          send(parent, :on_join_called)
          raise "boom"
        end
      )

    send(pid, {:nodeup, :remote@host})
    assert_receive :on_join_called, 1000
    Process.sleep(20)

    assert ExRingRing.Cluster.members(pid) == %{}
    assert Process.alive?(pid)
    GenServer.stop(pid)
  end

  test "broadcast reaches a second cluster member" do
    {:ok, first} = ExRingRing.Cluster.start_link(name: unique_name(:cluster_first))
    {:ok, second} = ExRingRing.Cluster.start_link(name: unique_name(:cluster_second))

    on_exit(fn ->
      for pid <- [first, second], Process.alive?(pid), do: GenServer.stop(pid)
    end)

    assert length(:pg.get_members(:ex_ring_ring_cluster, :members)) >= 2
    assert :ok = ExRingRing.Cluster.join(first, :remote@host, [])

    # The broadcast handler runs on the peer; it ignores the message, so simply
    # verify both processes survived the delivery.
    Process.sleep(20)
    assert Process.alive?(first)
    assert Process.alive?(second)
  end

  defp unique_name(prefix) do
    :"#{prefix}_#{:erlang.unique_integer([:positive])}"
  end
end
