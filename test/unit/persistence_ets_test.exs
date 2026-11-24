defmodule ExRingRing.Persistence.EtsStoreTest do
  use ExUnit.Case, async: true

  alias ExRingRing.Domain.Entities.Node
  alias ExRingRing.Persistence.{Ets, EtsStore}

  test "cross-process read by table name" do
    ring = ExRingRing.make_from_keys([:a, :b, :c])
    {:ok, pid} = EtsStore.start_link(ring: ring)
    table = EtsStore.table(pid)

    parent = self()

    spawn(fn ->
      result = EtsStore.get_ring(table)
      send(parent, {:read, result})
    end)

    assert_receive {:read, {:ok, ^ring}}
    GenServer.stop(pid)
  end

  test "mutations update the table" do
    ring = ExRingRing.make_from_keys([:a])
    {:ok, pid} = EtsStore.start_link(ring: ring)
    table = EtsStore.table(pid)

    new_ring = EtsStore.add_node(pid, Node.make(:b))
    assert EtsStore.get_ring(table) == {:ok, new_ring}
    assert {:ok, 2} = EtsStore.get_node_count(table)
    assert {:ok, %Node{}} = EtsStore.find_node(table, "item")
    assert [%Node{}, %Node{}] = EtsStore.collect_nodes(table, "item", 2)

    EtsStore.remove_node(pid, :a)
    assert {:ok, 1} = EtsStore.get_node_count(table)
    GenServer.stop(pid)
  end

  test "put_ring replaces the ring" do
    {:ok, pid} = EtsStore.start_link(ring: ExRingRing.make_from_keys([:a]))
    table = EtsStore.table(pid)
    ring = ExRingRing.make_from_keys([:x, :y])
    assert :ok = EtsStore.put_ring(pid, ring)
    assert EtsStore.get_ring(table) == {:ok, ring}
    GenServer.stop(pid)
  end

  test "owner exit removes the table and readers get an error" do
    Process.flag(:trap_exit, true)
    {:ok, pid} = EtsStore.start_link(ring: ExRingRing.make_from_keys([:a]))
    table = EtsStore.table(pid)
    ref = Process.monitor(pid)

    Process.exit(pid, :kill)
    assert_receive {:DOWN, ^ref, :process, ^pid, :killed}

    assert {:error, :no_table} = Ets.get_ring(table)
  end

  test "low-level helpers refuse duplicate tables" do
    table = :"exrr_dup_#{:erlang.unique_integer([:positive])}"
    assert {:ok, ^table} = Ets.create_table(table, ExRingRing.make_from_keys([:a]))
    assert {:error, {:already_exists, ^table}} = Ets.create_table(table)
    assert :ok = Ets.delete_table(table)
  end
end
