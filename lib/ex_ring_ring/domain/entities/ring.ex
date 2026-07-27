defmodule ExRingRing.Domain.Entities.Ring do
  @moduledoc """
  Entity representing a consistent hash ring.

  The ring contains an implementation module, implementation state, and configuration.
  """
  @enforce_keys [:impl_module, :impl_state, :config]
  defstruct [:impl_module, :impl_state, :config]

  @type t :: %__MODULE__{
          impl_module: module(),
          impl_state: term(),
          config: ExRingRing.Domain.ValueObjects.HashConfig.t()
        }

  @doc """
  Creates a new ring.
  """
  @spec new(module(), term(), ExRingRing.Domain.ValueObjects.HashConfig.t()) :: t()
  def new(impl_module, impl_state, config) do
    %__MODULE__{impl_module: impl_module, impl_state: impl_state, config: config}
  end

  @doc """
  Gets the implementation module.
  """
  @spec get_impl_module(t()) :: module()
  def get_impl_module(%__MODULE__{impl_module: mod}), do: mod

  @doc """
  Gets the implementation module (alias).
  """
  @spec get_implementation(t()) :: module()
  def get_implementation(%__MODULE__{impl_module: mod}), do: mod

  @doc """
  Gets the implementation state.
  """
  @spec get_impl_state(t()) :: term()
  def get_impl_state(%__MODULE__{impl_state: state}), do: state

  @doc """
  Gets the implementation state (alias).
  """
  @spec get_state(t()) :: term()
  def get_state(%__MODULE__{impl_state: state}), do: state

  @doc """
  Gets the configuration.
  """
  @spec get_config(t()) :: ExRingRing.Domain.ValueObjects.HashConfig.t()
  def get_config(%__MODULE__{config: config}), do: config

  @doc """
  Checks if the given term is a valid ring.
  """
  @spec is_ring(term()) :: boolean()
  def is_ring(%__MODULE__{}), do: true
  def is_ring(_), do: false

  @doc """
  Updates the implementation state.
  """
  @spec update_state(t(), term()) :: t()
  def update_state(%__MODULE__{} = ring, new_state) do
    %{ring | impl_state: new_state}
  end
end
