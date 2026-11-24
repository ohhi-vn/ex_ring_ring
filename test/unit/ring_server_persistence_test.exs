defmodule ExRingRing.RingServerPersistenceTest do
  use ExUnit.Case, async: true

  alias ExRingRing.Domain.Entities.Node
  alias ExRingRing.Persistence.File, as: RingFile

  setup do
    dir = Path.join(System.tmp_dir!(), "exrr_rs_persist_#{:erlang.unique_integer([:positive])}")
    on_exit(fn -> File.rm_rf(dir) end)
    {:ok, path: Path.join(dir, "ring.er")}
  end

  test "loads persisted ring on startup", %{path: path} do
    persisted = ExRingRing.make_from_keys([:a, :b, :c])
    :ok = RingFile.save(persisted, path)

    fallback = ExRingRing.make_from_keys([:x])
    {:ok, pid} = ExRingRing.RingServer.start_link(fallback, persist_path: path)

    assert ExRingRing.RingServer.get_ring(pid) == persisted
    GenServer.stop(pid)
  end

  test "saves on mutation", %{path: path} do
    ring = ExRingRing.make_from_keys([:a])
    {:ok, pid} = ExRingRing.RingServer.start_link(ring, persist_path: path)

    new_ring = ExRingRing.RingServer.add_node(pid, Node.make(:b))
    assert RingFile.load!(path) == new_ring
    GenServer.stop(pid)
  end

  test "missing file falls back and creates on first mutation", %{path: path} do
    ring = ExRingRing.make_from_keys([:a])
    {:ok, pid} = ExRingRing.RingServer.start_link(ring, persist_path: path)

    assert ExRingRing.RingServer.get_ring(pid) == ring
    refute File.exists?(path)

    ExRingRing.RingServer.remove_node(pid, :a)
    assert File.exists?(path)
    assert RingFile.load!(path) == ExRingRing.RingServer.get_ring(pid)
    GenServer.stop(pid)
  end

  test "manual save and load", %{path: path} do
    ring = ExRingRing.make_from_keys([:a])
    {:ok, pid} = ExRingRing.RingServer.start_link(ring, persist_path: path)

    assert :ok = ExRingRing.RingServer.save(pid)
    assert RingFile.load!(path) == ring

    other = ExRingRing.make_from_keys([:x, :y])
    :ok = RingFile.save(other, path)
    assert {:ok, ^other} = ExRingRing.RingServer.load(pid, path)
    assert ExRingRing.RingServer.get_ring(pid) == other
    GenServer.stop(pid)
  end

  test "save without persist path returns error" do
    {:ok, pid} = ExRingRing.RingServer.start_link(ExRingRing.make_from_keys([:a]))
    assert {:error, :no_persist_path} = ExRingRing.RingServer.save(pid)
    GenServer.stop(pid)
  end

  test "async persistence saves on mutation", %{path: path} do
    ring = ExRingRing.make_from_keys([:a])

    {:ok, pid} =
      ExRingRing.RingServer.start_link(ring, persist_path: path, persist_async: true)

    new_ring = ExRingRing.RingServer.add_node(pid, Node.make(:b))
    assert_file_eventually_equals(path, new_ring)
    GenServer.stop(pid)
  end

  defp assert_file_eventually_equals(path, expected, attempts \\ 50)

  defp assert_file_eventually_equals(_path, _expected, 0) do
    flunk("file was not persisted in time")
  end

  defp assert_file_eventually_equals(path, expected, attempts) do
    case RingFile.load(path) do
      {:ok, ^expected} -> :ok
      _ -> Process.sleep(10) && assert_file_eventually_equals(path, expected, attempts - 1)
    end
  end
end
