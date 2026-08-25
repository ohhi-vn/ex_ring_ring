defmodule ExRingRing.Domain.Services.HashRing do
  @moduledoc """
  Domain service behavior for hash ring operations.

  This defines the contract for hash ring implementations.
  """
  @type node_map :: %{term() => ExRingRing.Domain.Entities.Node.t()}
  @type item :: term()
  @type fold_fun :: (ExRingRing.Domain.Entities.Node.t(), term() -> {boolean(), term()})

  @callback make(
              [ExRingRing.Domain.Entities.Node.t()],
              ExRingRing.Domain.ValueObjects.HashConfig.t()
            ) :: term()
  @callback add_nodes([ExRingRing.Domain.Entities.Node.t()], term()) :: term()
  @callback remove_nodes([term()], term()) :: term()
  @callback get_nodes(term()) :: node_map()
  @callback fold(fold_fun(), item(), term(), term()) :: term()
  @callback get_non_phantom_node_count(term()) :: non_neg_integer()
  @callback hash(item(), term()) :: non_neg_integer()
end
