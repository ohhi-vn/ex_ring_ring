defmodule ExRingRing.DoctestTest do
  use ExUnit.Case, async: true

  doctest ExRingRing
  doctest ExRingRing.RingServer
  doctest ExRingRing.Persistence
  doctest ExRingRing.Persistence.Codec
  doctest ExRingRing.Persistence.File
  doctest ExRingRing.Persistence.EtsStore
end
