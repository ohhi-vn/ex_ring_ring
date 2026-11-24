Code.require_file("support.exs", __DIR__)

options = BenchSupport.options()
extra_node = ExRingRing.Domain.Entities.Node.make(:bench_added)

inputs =
  for implementation <- [:static, :dynamic],
      size <- 1..5,
      into: %{} do
    {"#{implementation}_#{size}", BenchSupport.ring(size, implementation)}
  end

IO.puts("\n== Scaling 1..5 nodes: ring updates ==")

Benchee.run(
  %{
    "ring.add_node" => fn ring ->
      ExRingRing.add_node(ring, extra_node)
    end
  },
  Keyword.merge(options, inputs: inputs)
)

IO.puts("\n== Scaling 1..5 nodes: reads ==")

Benchee.run(
  %{
    "find_node" => fn ring -> ExRingRing.find_node(ring, "bench_item") end,
    "collect_nodes(3)" => fn ring -> ExRingRing.collect_nodes(ring, "bench_item", 3) end
  },
  Keyword.merge(options, inputs: inputs)
)

IO.puts("\n== Scaling 1..5 nodes: persisted RingServer updates ==")

Benchee.run(
  %{
    "ring_server.add_node + persist" => fn {server, path} ->
      ExRingRing.RingServer.add_node(server, extra_node)
      {server, path}
    end
  },
  Keyword.merge(options,
    inputs: inputs,
    before_each: fn ring ->
      path = Path.join(BenchSupport.tmp_dir(), "ring_server.er")
      {:ok, server} = ExRingRing.RingServer.start_link(ring, persist_path: path)
      {server, path}
    end,
    after_each: fn {server, path} ->
      if Process.alive?(server), do: GenServer.stop(server, :normal)
      BenchSupport.cleanup(Path.dirname(path))
    end
  )
)
