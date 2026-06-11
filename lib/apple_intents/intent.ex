defmodule AppleIntents.Intent do
  @moduledoc """
  Behaviour and macro for App Intents fulfillment handlers.
  """

  alias AppleIntents.Context

  @type handler_result :: {:ok, map()} | {:error, term()}

  @callback handle(map(), Context.t()) :: handler_result()
  @callback intent_id() :: String.t()
  @callback delegated_task() :: String.t() | module() | nil
  @callback require_approval?() :: boolean()

  @optional_callbacks handle: 2, delegated_task: 0, require_approval?: 0

  defmacro __using__(opts) do
    intent = Keyword.fetch!(opts, :intent)
    domain = Keyword.get(opts, :domain)

    quote bind_quoted: [intent: intent, domain: domain] do
      @behaviour AppleIntents.Intent
      @intent_id intent
      @intent_domain domain

      def intent_id, do: @intent_id
      def domain, do: @intent_domain
      def delegated_task, do: nil
      def require_approval?, do: false

      defoverridable delegated_task: 0, require_approval?: 0
    end
  end
end
