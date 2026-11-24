Code.require_file("support.exs", __DIR__)

options = BenchSupport.options()
items = BenchSupport.item_pool()

inputs =
  for implementation <- [:static, :dynamic],
      size <- 1..5,
      into: %{} do
    {"#{implementation}_#{size}", BenchSupport.ring(size, implementation)}
  end

IO.puts("\n== Mixed workload: 60% reads / 40% writes, 100K items ==")

Benchee.run(
  %{
    "mixed 60/40" => fn state -> BenchSupport.mixed_step(state) end
  },
  Keyword.merge(options,
    inputs: inputs,
    before_each: fn ring -> BenchSupport.mixed_state(ring, items) end
  )
)
