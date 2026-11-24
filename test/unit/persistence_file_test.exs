defmodule ExRingRing.Persistence.FileTest do
  use ExUnit.Case, async: true

  alias ExRingRing.Domain.Entities.Node
  alias ExRingRing.Persistence.File, as: RingFile

  setup do
    dir = Path.join(System.tmp_dir!(), "exrr_file_test_#{:erlang.unique_integer([:positive])}")
    on_exit(fn -> File.rm_rf(dir) end)
    {:ok, dir: dir}
  end

  test "save then load round-trips a ring", %{dir: dir} do
    ring = ExRingRing.make_from_keys([:a, :b, :c], virtual_node_count: 32)
    path = Path.join(dir, "nested/ring.er")

    assert :ok = RingFile.save(ring, path)
    assert File.exists?(path)
    assert {:ok, ^ring} = RingFile.load(path)
  end

  test "preserves weighted and phantom nodes", %{dir: dir} do
    nodes = [Node.make(:a, "data_a", weight: 2), Node.make(:b, "data_b", weight: 0)]
    ring = ExRingRing.make(nodes)
    path = Path.join(dir, "ring.er")

    :ok = RingFile.save(ring, path)
    {:ok, loaded} = RingFile.load(path)
    assert loaded == ring
    assert ExRingRing.get_nodes(loaded) == ExRingRing.get_nodes(ring)
  end

  test "load missing file returns error", %{dir: dir} do
    assert {:error, {:file_read, :enoent, _path}} = RingFile.load(Path.join(dir, "missing.er"))
  end

  test "pre-existing file remains intact on failed save", %{dir: dir} do
    ring = ExRingRing.make_from_keys([:a, :b])
    path = Path.join(dir, "ring.er")
    :ok = RingFile.save(ring, path)

    assert {:error, _} = RingFile.save(:not_a_ring, path)
    assert {:ok, ^ring} = RingFile.load(path)
  end

  test "bang variants raise on failure", %{dir: dir} do
    ring = ExRingRing.make_from_keys([:a])

    assert_raise ArgumentError, fn -> RingFile.save!(ring, "") end
    assert_raise ArgumentError, fn -> RingFile.load!(Path.join(dir, "missing.er")) end
  end

  test "bang save succeeds", %{dir: dir} do
    ring = ExRingRing.make_from_keys([:a])
    path = Path.join(dir, "ring.er")
    assert :ok = RingFile.save!(ring, path)
    assert RingFile.load!(path) == ring
  end

  test "emits persistence telemetry events" do
    event = [:ex_ring_ring, :persist, :save]
    parent = self()

    handler = fn ^event, measurements, metadata, _config ->
      send(parent, {:telemetry, measurements, metadata})
    end

    :telemetry.attach("exrr-test-save", event, handler, nil)
    on_exit(fn -> :telemetry.detach("exrr-test-save") end)

    ring = ExRingRing.make_from_keys([:a])

    path =
      Path.join(System.tmp_dir!(), "exrr_telemetry_#{:erlang.unique_integer([:positive])}.er")

    on_exit(fn -> File.rm(path) end)

    :ok = RingFile.save(ring, path)
    assert_receive {:telemetry, %{byte_size: size}, %{backend: :file}} when size > 0
  end
end
