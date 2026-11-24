Code.require_file("support.exs", __DIR__)

alias ExRingRing.Persistence.{Codec, Ets, File}

ring = BenchSupport.ring(100)
binary = BenchSupport.encoded(ring)
legacy_binary = :erlang.term_to_binary({:ex_ring_ring, 1, ring}, [:compressed])
options = BenchSupport.options()

IO.puts("\n== Persistence: codec ==")

Benchee.run(
  %{
    "codec.encode (compact)" => fn -> Codec.encode(ring) end,
    "codec.encode (compressed)" => fn -> Codec.encode(ring, compress: true) end,
    "codec.decode (compact)" => fn -> Codec.decode(binary) end,
    "codec.decode (legacy full state)" => fn -> Codec.decode(legacy_binary) end
  },
  options
)

IO.puts("\n== Persistence: file store ==")

Benchee.run(
  %{
    "file.save" => fn path ->
      :ok = File.save(ring, path)
      path
    end,
    "file.load" => fn path ->
      {:ok, _ring} = File.load(path)
      path
    end
  },
  Keyword.merge(options,
    before_each: fn _ ->
      path = Path.join(BenchSupport.tmp_dir(), "ring.er")
      :ok = File.save(ring, path)
      path
    end,
    after_each: fn path -> BenchSupport.cleanup(Path.dirname(path)) end
  )
)

IO.puts("\n== Persistence: ETS store ==")

Benchee.run(
  %{
    "ets.put_ring" => fn table ->
      :ok = Ets.put_ring(table, ring)
      table
    end,
    "ets.get_ring" => fn table ->
      {:ok, _ring} = Ets.get_ring(table)
      table
    end
  },
  Keyword.merge(options,
    before_each: fn _ ->
      table = :"bench_ets_#{:erlang.unique_integer([:positive])}"
      {:ok, ^table} = Ets.create_table(table, ring)
      table
    end,
    after_each: fn table -> Ets.delete_table(table) end
  )
)

IO.puts("\n== Persistence: RingServer ==")

extra_node = ExRingRing.Domain.Entities.Node.make(:bench_extra)

for {label, async?} <- [{"sync", false}, {"async", true}] do
  Benchee.run(
    %{
      "ring_server.add_node (persist #{label})" => fn {server, path} ->
        ExRingRing.RingServer.add_node(server, extra_node)
        {server, path}
      end
    },
    Keyword.merge(options,
      before_each: fn _ ->
        path = Path.join(BenchSupport.tmp_dir(), "ring_server.er")

        {:ok, server} =
          ExRingRing.RingServer.start_link(ring,
            persist_path: path,
            persist_async: async?
          )

        {server, path}
      end,
      after_each: fn {server, path} ->
        if Process.alive?(server), do: GenServer.stop(server, :normal)
        BenchSupport.cleanup(Path.dirname(path))
      end
    )
  )
end
