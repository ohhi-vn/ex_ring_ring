defmodule ExRingRing.Infrastructure.HashAlgorithmsTest do
  use ExUnit.Case, async: true

  alias ExRingRing.Infrastructure.HashAlgorithms

  @algorithms [:md5, :sha, :sha256, :crc32, :phash2]

  test "supported_algorithms/0 lists all algorithms" do
    assert Enum.sort(HashAlgorithms.supported_algorithms()) == Enum.sort(@algorithms)
  end

  test "supported?/1" do
    for algo <- @algorithms do
      assert HashAlgorithms.supported?(algo)
    end

    refute HashAlgorithms.supported?(:sha512)
    refute HashAlgorithms.supported?("md5")
  end

  test "get_algorithm/1 resolves each algorithm module" do
    assert HashAlgorithms.get_algorithm(:md5) == ExRingRing.Infrastructure.HashAlgorithms.MD5

    assert HashAlgorithms.get_algorithm(:phash2) ==
             ExRingRing.Infrastructure.HashAlgorithms.PHash2
  end

  test "get_algorithm/1 raises on unknown algorithm" do
    assert_raise ArgumentError, fn -> HashAlgorithms.get_algorithm(:nope) end
  end

  test "hash/2 is deterministic and non-negative for every algorithm" do
    for algo <- @algorithms do
      h1 = HashAlgorithms.hash(algo, "item")
      h2 = HashAlgorithms.hash(algo, "item")
      assert is_integer(h1) and h1 >= 0
      assert h1 == h2
      refute HashAlgorithms.hash(algo, "other") == h1
    end
  end

  test "hash_byte_size/1 matches documented sizes" do
    sizes = %{
      md5: 16,
      sha: 20,
      sha256: 32,
      crc32: 4,
      phash2: 4
    }

    for {algo, size} <- sizes do
      assert HashAlgorithms.hash_byte_size(algo) == size
    end
  end

  test "each implementation reports its own name" do
    for algo <- @algorithms do
      assert HashAlgorithms.get_algorithm(algo).algorithm_name() == algo
    end
  end
end
