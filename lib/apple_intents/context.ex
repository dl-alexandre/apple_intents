defmodule AppleIntents.Context do
  @moduledoc """
  Execution context passed to intent handlers.
  """

  alias AppleIntents.Config
  alias AppleIntents.Payload

  defstruct [
    :payload,
    :config,
    dry_run: false,
    approved: false,
    metadata: %{}
  ]

  @type t :: %__MODULE__{
          payload: Payload.t(),
          config: Config.t(),
          dry_run: boolean(),
          approved: boolean(),
          metadata: map()
        }

  @spec build(Payload.t(), keyword()) :: t()
  def build(%Payload{} = payload, opts \\ []) do
    config = Config.load(opts)

    %__MODULE__{
      payload: payload,
      config: config,
      dry_run: Keyword.get(opts, :dry_run, config.dry_run),
      approved: Keyword.get(opts, :approved, false),
      metadata: Keyword.get(opts, :metadata, %{})
    }
  end
end
