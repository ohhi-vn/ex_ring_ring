defmodule BenchSupport do
  @moduledoc """
  Shared fixtures and Benchee options for the benchmark scripts.
  """

  alias ExRingRing.Domain.Entities.Node
  alias ExRingRing.Persistence.Codec

  @default_item_count 100_000

  @doc "Creates a unique temporary directory for benchmark artifacts."
  def tmp_dir do
    dir = Path.join(System.tmp_dir!(), "exrr_bench_#{:erlang.unique_integer([:positive])}")
    File.mkdir_p!(dir)
    dir
  end

  @doc "Removes a temporary directory created by `tmp_dir/0`."
  def cleanup(dir), do: File.rm_rf(dir)

  @doc "Builds `count` numbered nodes."
  def nodes(count) when count <= 0, do: []

  def nodes(count) do
    Enum.map(1..count, fn i -> Node.make(:"node_#{i}", "data_#{i}") end)
  end

  @doc "Builds a ring with `count` nodes using the given implementation."
  def ring(count, implementation \\ :static) do
    ExRingRing.make(nodes(count), implementation: implementation)
  end

  @doc "Encodes a ring for decode benchmarks."
  def encoded(ring), do: Codec.encode(ring)

  @doc "Builds a tuple of at least 100K distinct item keys for read workloads."
  def item_pool(count \\ @default_item_count) when count > 0 do
    1..count |> Enum.map(&"item_#{&1}") |> List.to_tuple()
  end

  @doc "A node used by write steps in mixed workloads."
  def extra_node, do: Node.make(:bench_extra, "extra")

  @doc "Creates the initial state for a mixed read/write scenario."
  def mixed_state(ring, items) do
    %{ring: ring, items: items, extra: extra_node(), counter: 0}
  end

  @doc """
  Performs one operation from the 60/40 mixed workload.

  Three out of every five calls are reads over the 100K item pool; the other two
  add and remove the extra node so the input ring does not drift in size.
  """
  def mixed_step(%{ring: ring, items: items, extra: extra} = state) do
    counter = state.counter + 1

    if rem(counter, 5) < 3 do
      ExRingRing.find_node(ring, elem(items, rem(counter, tuple_size(items))))
    else
      ring
      |> ExRingRing.add_node(extra)
      |> ExRingRing.remove_node(Node.get_key(extra))
    end

    %{state | counter: counter}
  end

  @doc """
  Benchee options. `BENCH_SMOKE=1` shortens runs for verification.
  """
  def options do
    if System.get_env("BENCH_SMOKE") == "1" do
      [time: 0.1, warmup: 0.05]
    else
      [time: 2, warmup: 1, memory_time: 1]
    end
  end
end