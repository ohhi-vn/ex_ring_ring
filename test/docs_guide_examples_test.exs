defmodule ExRingRing.Docs.GuideExamplesTest do
  use ExUnit.Case, async: true

  @guides Path.wildcard(Path.expand("../guides/*.md", __DIR__))

  test "all guide code blocks are syntactically valid" do
    assert length(@guides) > 0

    total_blocks =
      @guides
      |> Enum.map(&File.read!/1)
      |> Enum.map(&extract_elixir_blocks/1)
      |> Enum.map(&length/1)
      |> Enum.sum()

    assert total_blocks > 0

    for guide <- @guides do
      content = File.read!(guide)
      blocks = extract_elixir_blocks(content)

      for {block, line} <- blocks do
        assert {:ok, _} = Code.string_to_quoted(block),
               "invalid elixir example in #{guide} near line #{line}:\n#{block}"
      end
    end
  end

  # Extracts fenced elixir blocks as {source, starting_line}. A block preceded
  # by an HTML `<!-- noverify -->` comment on the line before the fence is
  # skipped, because it depends on state established by an earlier block.
  defp extract_elixir_blocks(content) do
    content
    |> String.split("\n")
    |> Enum.with_index(1)
    |> extract([], false)
    |> Enum.reverse()
  end

  defp extract([], acc, _skip), do: acc

  defp extract([{line, n} | rest], acc, skip) do
    cond do
      String.contains?(line, "<!-- noverify -->") ->
        extract(rest, acc, true)

      String.match?(line, ~r/^\s*```elixir\s*$/) ->
        {body, remaining} =
          Enum.split_while(rest, fn {l, _} -> not String.match?(l, ~r/^\s*```\s*$/) end)

        remaining = Enum.drop(remaining, 1)
        block = body |> Enum.map(&elem(&1, 0)) |> Enum.join("\n")

        acc = if skip, do: acc, else: [{block, n + 1} | acc]
        extract(remaining, acc, false)

      true ->
        extract(rest, acc, skip)
    end
  end
end
