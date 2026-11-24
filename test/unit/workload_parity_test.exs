defmodule ExRingRing.WorkloadParityTest do
  use ExUnit.Case, async: true

  alias ExRingRing.Domain.Entities.Node

  @defs [a: 1, b: 3, c: 0, d: 0.5, e: 2, f: 0.25]

  defp to_nodes(defs) do
    Enum.map(defs, fn {k, w} -> Node.make(k, k, w) end)
  end

  test "high-volume find parity across implementations" do
    opts = [hash_algorithm: :md5, virtual_node_count: 64, max_hash_byte_size: 4]
    static = ExRingRing.make(to_nodes(@defs), opts ++ [implementation: :static])
    dynamic = ExRingRing.make(to_nodes(@defs), opts ++ [implementation: :dynamic])

    for i <- 1..5000 do
      item = "item_#{i}"
      {:ok, s} = ExRingRing.find_node(static, item)
      {:ok, d} = ExRingRing.find_node(dynamic, item)
      assert s.key == d.key, "divergence at #{item}"
    end
  end

  test "high-volume collect parity" do
    opts = [hash_algorithm: :crc32, virtual_node_count: 32, max_hash_byte_size: 2]
    static = ExRingRing.make(to_nodes(@defs), opts ++ [implementation: :static])
    dynamic = ExRingRing.make(to_nodes(@defs), opts ++ [implementation: :dynamic])

    for i <- 1..1000 do
      item = "replica_#{i}"
      cs = ExRingRing.collect_nodes(static, item, 10) |> Enum.map(& &1.key)
      cd = ExRingRing.collect_nodes(dynamic, item, 10) |> Enum.map(& &1.key)
      assert cs == cd, "collect divergence at #{item}"
    end
  end

  test "ownership invariants under randomized churn" do
    opts = [hash_algorithm: :crc32, virtual_node_count: 16, max_hash_byte_size: 1]
    seed = :rand.seed_s(:exsss, 42)

    {ring_s, ring_d} =
      Enum.reduce(
        1..200,
        {ExRingRing.make(to_nodes(a: 1, b: 1), opts ++ [implementation: :static]),
         ExRingRing.make(to_nodes(a: 1, b: 1), opts ++ [implementation: :dynamic])},
        fn i, {rs, rd} ->
          {r, seed} = :rand.uniform_s(seed)
          _ = seed

          cond do
            r < 0.33 ->
              key = :"n#{rem(i, 5)}"

              {ExRingRing.add_node(rs, Node.make(key, key, :rand.uniform() * 2)),
               ExRingRing.add_node(rd, Node.make(key, key, :rand.uniform() * 2))}

            r < 0.66 ->
              key = :"n#{rem(i, 5)}"
              {ExRingRing.remove_node(rs, key), ExRingRing.remove_node(rd, key)}

            true ->
              {rs, rd}
          end
        end
      )

    # parity check
    for i <- 1..500 do
      item = "churn_item_#{i}"

      case {ExRingRing.find_node(ring_s, item), ExRingRing.find_node(ring_d, item)} do
        {{:ok, s}, {:ok, d}} -> assert s.key == d.key
        {:error, :error} -> :ok
        _ -> flunk("result mismatch at #{item}")
      end
    end

    assert true
  end
end
