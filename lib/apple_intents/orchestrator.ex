defmodule AppleIntents.Orchestrator do
  @moduledoc """
  Behaviour for routing delegated intent work to external orchestrators.
  """

  alias AppleIntents.Context

  @type task_ref :: module() | String.t()

  @callback run(task_ref(), map(), Context.t(), keyword()) ::
              {:ok, map()} | {:error, term()}

  @optional_callbacks run: 4
end
