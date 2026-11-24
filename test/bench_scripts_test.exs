defmodule ExRingRing.BenchScriptsTest do
  use ExUnit.Case, async: true

  @scripts Path.wildcard(Path.expand("../bench/*.exs", __DIR__))

  test "all benchmark scripts are syntactically valid" do
    assert length(@scripts) == 6

    for script <- @scripts do
      assert {:ok, _} = Code.string_to_quoted(File.read!(script)),
             "invalid benchmark script: #{script}"
    end
  end
end
