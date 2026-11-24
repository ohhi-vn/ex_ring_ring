defmodule ExRingRing.PersistenceCoverageTest do
  use ExUnit.Case, async: true

  alias ExRingRing.Persistence
  alias ExRingRing.Persistence.{Codec, Ets, EtsStore}
  alias ExRingRing.Persistence.File, as: RingFile

  setup do
    dir = Path.join(System.tmp_dir!(), "exrr_cov_#{:erlang.unique_integer([:positive])}")
    File.mkdir_p!(dir)
    on_exit(fn -> File.rm_rf(dir) end)
    {:ok, dir: dir}
  end

  # Facade delegates

  test "facade delegates encode, decode and decode!" do
    ring = ExRingRing.make_from_keys([:a, :b])

    binary = Persistence.encode(ring)
    assert {:ok, ^ring} = Persistence.decode(binary)
    assert Persistence.decode!(binary) == ring
  end

  test "facade delegates file helpers", %{dir: dir} do
    ring = ExRingRing.make_from_keys([:a, :b])
    path = Path.join(dir, "facade.er")

    assert :ok = Persistence.save(ring, path)
    assert {:ok, ^ring} = Persistence.load(path)
    assert :ok = Persistence.save!(ring, path)
    assert Persistence.load!(path) == ring
  end

  test "facade delegates ets_store" do
    assert {:ok, store} = Persistence.ets_store(ring: ExRingRing.make_from_keys([:a]))
    assert is_pid(store)
    GenServer.stop(store)
  end

  # Codec error branches

  test "codec reports unsupported versions" do
    binary = :erlang.term_to_binary({:ex_ring_ring, 2, :anything})
    assert Codec.decode(binary) == {:error, {:unsupported_version, 2}}
  end

  test "codec reports invalid format" do
    assert Codec.decode(:erlang.term_to_binary(:not_an_envelope)) == {:error, :invalid_format}
  end

  test "codec reports non-binary input" do
    assert {:error, {:invalid_input, :oops}} = Codec.decode(:oops)
  end

  # ETS low-level branches

  test "ETS nil put clears the row and table absence is reported" do
    table = unique_atom(:ets_cov)
    unknown = unique_atom(:ets_unknown)

    assert {:error, :no_table} = Ets.get_ring(unknown)

    assert {:ok, ^table} = Ets.create_table(table)
    assert {:error, :not_found} = Ets.get_ring(table)

    ring = ExRingRing.make_from_keys([:a])
    assert :ok = Ets.put_ring(table, ring)
    assert {:ok, ^ring} = Ets.get_ring(table)

    assert :ok = Ets.put_ring(table, nil)
    assert {:error, :not_found} = Ets.get_ring(table)
    assert :ok = Ets.delete_table(table)
  end

  test "ETS store init fails when table already exists" do
    Process.flag(:trap_exit, true)
    table = unique_atom(:ets_dup)
    {:ok, store} = EtsStore.start_link(table: table, ring: ExRingRing.make_from_keys([:a]))

    assert {:error, {:already_exists, ^table}} =
             EtsStore.start_link(table: table, ring: ExRingRing.make_from_keys([:b]))

    GenServer.stop(store)
  end

  # EtsStore client branches

  test "EtsStore reads via pid" do
    ring = ExRingRing.make_from_keys([:a, :b])
    {:ok, store} = EtsStore.start_link(ring: ring)

    assert EtsStore.get_ring(store) == {:ok, ring}
    assert {:ok, nodes} = EtsStore.get_nodes(store)
    assert length(nodes) == 2
    assert {:ok, 2} = EtsStore.get_node_count(store)
    assert {:ok, %ExRingRing.Domain.Entities.Node{}} = EtsStore.find_node(store, "item")

    assert [%ExRingRing.Domain.Entities.Node{}, %ExRingRing.Domain.Entities.Node{}] =
             EtsStore.collect_nodes(store, "item", 2)

    GenServer.stop(store)
  end

  test "EtsStore bulk mutations and explicit options" do
    table = unique_atom(:ets_opts)
    name = unique_atom(:ets_name)
    ring = ExRingRing.make_from_keys([:a])
    {:ok, store} = EtsStore.start_link(name: name, table: table, ring: ring)

    assert EtsStore.table(store) == table

    new_ring =
      ExRingRing.make([
        ExRingRing.Domain.Entities.Node.make(:a),
        ExRingRing.Domain.Entities.Node.make(:b)
      ])

    assert ^new_ring = EtsStore.add_nodes(store, [ExRingRing.Domain.Entities.Node.make(:b)])
    assert EtsStore.get_ring(table) == {:ok, new_ring}

    assert ^ring = EtsStore.remove_nodes(store, [:b])
    assert EtsStore.get_ring(table) == {:ok, ring}

    GenServer.stop(store)
  end

  # File failure branches

  test "file load reports corrupt content", %{dir: dir} do
    path = Path.join(dir, "corrupt.er")
    File.write!(path, "not a ring")
    assert RingFile.load(path) == {:error, :decode_failed}
  end

  test "file save reports failed parent directory creation", %{dir: dir} do
    parent = Path.join(dir, "regular_file")
    File.write!(parent, "i am not a directory")

    assert {:error, {:mkdir_failed, _}} =
             RingFile.save(ExRingRing.make_from_keys([:a]), Path.join(parent, "ring.er"))
  end

  test "file save reports failed rename when target is a directory", %{dir: dir} do
    target = Path.join(dir, "target_dir")
    File.mkdir_p!(target)

    assert {:error, {:rename_failed, _}} =
             RingFile.save(ExRingRing.make_from_keys([:a]), target)
  end

  defp unique_atom(prefix) do
    :"#{prefix}_#{:erlang.unique_integer([:positive])}"
  end
end
