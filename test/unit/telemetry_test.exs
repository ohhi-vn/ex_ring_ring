defmodule ExRingRing.TelemetryTest do
  use ExUnit.Case, async: true

  setup do
    handler_id = "test-handler-#{System.unique_integer()}"

    :telemetry.attach_many(
      handler_id,
      [
        [:ex_ring_ring, :make],
        [:ex_ring_ring, :find_node],
        [:ex_ring_ring, :collect_nodes]
      ],
      fn event, measurements, metadata, pid ->
        send(pid, {:telemetry, event, measurements, metadata})
      end,
      self()
    )

    on_exit(fn -> :telemetry.detach(handler_id) end)
    :ok
  end

  test "make emits telemetry event" do
    _ring = ExRingRing.make_from_keys([:a, :b])
    assert_receive {:telemetry, [:ex_ring_ring, :make], %{node_count: 2}, _}, 1000
  end

  test "find_node emits telemetry event" do
    ring = ExRingRing.make_from_keys([:a, :b])
    _ = ExRingRing.find_node(ring, "item")
    assert_receive {:telemetry, [:ex_ring_ring, :find_node], %{duration: _}, _}, 1000
  end
end

defmodule ExRingRing.TelemetryCoverageTest do
  use ExUnit.Case, async: true

  test "span re-raises and emits error event" do
    handler_id = "err-handler-#{System.unique_integer()}"

    :telemetry.attach(
      handler_id,
      [:ex_ring_ring, :boom],
      fn _e, _m, meta, pid ->
        send(pid, {:boom_meta, meta})
      end,
      self()
    )

    assert_raise RuntimeError, fn ->
      ExRingRing.Telemetry.span([:ex_ring_ring, :boom], %{x: 1}, fn -> raise "boom" end)
    end

    assert_receive {:boom_meta, %{result: :error}}, 1000
    :telemetry.detach(handler_id)
  end

  test "emit returns ok" do
    assert :ok = ExRingRing.Telemetry.emit([:ex_ring_ring, :noop], %{}, %{})
  end
end
