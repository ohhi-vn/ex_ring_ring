defmodule ExRingRing.Domain.ValueObjects.HashConfigTest do
  use ExUnit.Case, async: true

  alias ExRingRing.Domain.Entities.Node
  alias ExRingRing.Domain.ValueObjects.HashConfig

  test "defaults" do
    config = HashConfig.new()
    assert HashConfig.get_algorithm(config) == :md5
    assert HashConfig.get_virtual_node_count(config) == 256
    assert HashConfig.get_max_hash_byte_size(config) == 4
  end

  test "hash_mask matches max_hash_byte_size" do
    config = HashConfig.new(max_hash_byte_size: 2)
    assert HashConfig.get_max_hash_byte_size(config) == 2
    assert HashConfig.get_hash_mask(config) == 0xFFFF
  end

  test "hash_algorithm option (canonical) is honored" do
    config = HashConfig.new(hash_algorithm: :crc32, max_hash_byte_size: 16)
    assert HashConfig.get_algorithm(config) == :crc32
    assert HashConfig.get_max_hash_byte_size(config) == 4
    assert HashConfig.get_hash_mask(config) == 0xFFFFFFFF
  end

  test ":algorithm alias is accepted" do
    assert HashConfig.new(algorithm: :sha256).algorithm == :sha256
  end

  describe "calc_virtual_node_count/2" do
    test "scales base count by weight" do
      config = HashConfig.new(virtual_node_count: 100)
      node = Node.make(:a, :a, 2)
      assert HashConfig.calc_virtual_node_count(config, node) == 200
    end

    test "positive weight always yields at least one vnode" do
      config = HashConfig.new(virtual_node_count: 100)
      node = Node.make(:a, :a, 0.001)
      assert HashConfig.calc_virtual_node_count(config, node) == 1
    end

    test "zero weight (phantom) yields zero vnodes" do
      config = HashConfig.new(virtual_node_count: 256)
      node = Node.make(:a, :a, 0)
      assert HashConfig.calc_virtual_node_count(config, node) == 0
    end

    test "raw arity clamps positive weights and zeroes non-positive" do
      assert HashConfig.calc_virtual_node_count(256, 0.0001) == 1
      assert HashConfig.calc_virtual_node_count(256, 1.5) == 384
      assert HashConfig.calc_virtual_node_count(256, 0) == 0
    end
  end

  describe "validation" do
    test "raises on unknown algorithm" do
      assert_raise ArgumentError, ~r/Unsupported algorithm: nope/, fn ->
        HashConfig.new(hash_algorithm: :nope)
      end
    end

    test "raises on zero or negative virtual_node_count" do
      assert_raise ArgumentError, ~r/virtual_node_count must be a positive integer/, fn ->
        HashConfig.new(virtual_node_count: 0)
      end
    end

    test "raises on non-integer max_hash_byte_size" do
      assert_raise ArgumentError, ~r/max_hash_byte_size must be a positive integer/, fn ->
        HashConfig.new(max_hash_byte_size: 1.5)
      end
    end
  end
end
