defmodule ExRingRing.Telemetry do
  @moduledoc """
  Telemetry helpers for ExRingRing operations.

  Events are emitted only when the `:telemetry` application is available,
  so the core library works without the optional dependency.
  """

  @doc """
  Emits a telemetry event if `:telemetry` is loaded.
  """
  @spec emit([atom()], map(), map()) :: :ok
  def emit(event, measurements \\ %{}, metadata \\ %{}) do
    if telemetry_available?() do
      apply(:telemetry, :execute, [event, measurements, metadata])
    end

    :ok
  end

  @doc """
  Wraps a function, emitting a telemetry event with duration measurement.
  """
  @spec span([atom()], map(), (-> result)) :: result when result: term()
  def span(event, metadata, fun) when is_function(fun, 0) do
    start = System.monotonic_time()

    try do
      result = fun.()
      duration = System.monotonic_time() - start
      emit(event, %{duration: duration}, Map.put(metadata, :result, :ok))
      result
    rescue
      e ->
        duration = System.monotonic_time() - start
        emit(event, %{duration: duration}, Map.put(metadata, :result, :error))
        reraise e, __STACKTRACE__
    end
  end

  defp telemetry_available? do
    Code.ensure_loaded?(:telemetry)
  end
end
