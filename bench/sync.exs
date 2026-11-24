Code.require_file("support.exs", __DIR__)

options = BenchSupport.options()
extra = BenchSupport.extra_node()

inputs =
  for implementation <- [:static, :dynamic],
      size <- 1..5,
      into: %{} do
    {"#{implementation}_#{size}", BenchSupport.ring(size, implementation)}
  end

remove_inputs = Map.new(inputs, fn {name, ring} -> {name, ExRingRing.add_node(ring, extra)} end)

IO.puts("\n== Sync latency: add_node ==")

for {label, async?} <- [{"in-memory", nil}, {"persist sync", false}, {"persist async", true}] do
  Benchee.run(
    %{
      "add_node (#{label})" => fn state ->
        case state do
          ring when is_map(ring) and not is_map_key(ring, :path) ->
            ExRingRing.add_node(ring, extra)

          {server, path} ->
            ExRingRing.RingServer.add_node(server, extra)
            {server, path}
        end
      end
    },
    Keyword.merge(options,
      inputs: inputs,
      before_each: fn ring ->
        case async? do
          nil ->
            ring

          async ->
            path = Path.join(BenchSupport.tmp_dir(), "ring.er")
            {:ok, server} =
              ExRingRing.RingServer.start_link(ring, persist_path: path, persist_async: async)

            {server, path}
        end
      end,
      after_each: fn
        ring when is_map(ring) -> :ok
        {server, path} ->
          if Process.alive?(server), do: GenServer.stop(server, :normal)
          BenchSupport.cleanup(Path.dirname(path))
      end
    )
  )
end

IO.puts("\n== Sync latency: remove_node ==")

for {label, async?} <- [{"in-memory", nil}, {"persist sync", false}, {"persist async", true}] do
  Benchee.run(
    %{
      "remove_node (#{label})" => fn state ->
        case state do
          ring when is_map(ring) and not is_map_key(ring, :path) ->
            ExRingRing.remove_node(ring, extra.key)

          {server, path} ->
            ExRingRing.RingServer.remove_node(server, extra.key)
            {server, path}
        end
      end
    },
    Keyword.merge(options,
      inputs: remove_inputs,
      before_each: fn ring ->
        case async? do
          nil ->
            ring

          async ->
            path = Path.join(BenchSupport.tmp_dir(), "ring.er")
            {:ok, server} =
              ExRingRing.RingServer.start_link(ring, persist_path: path, persist_async: async)

            {server, path}
        end
      end,
      after_each: fn
        ring when is_map(ring) -> :ok
        {server, path} ->
          if Process.alive?(server), do: GenServer.stop(server, :normal)
          BenchSupport.cleanup(Path.dirname(path))
      end
    )
  )
end
