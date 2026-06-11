defmodule AppleIntents.Router do
  @moduledoc """
  Intent-to-handler registry and dispatch.
  """

  alias AppleIntents.Context
  alias AppleIntents.Error
  alias AppleIntents.Orchestration
  alias AppleIntents.Response

  @type handler :: module()

  defmacro __using__(_opts) do
    quote do
      import AppleIntents.Router, only: [handlers: 1]
    end
  end

  @doc false
  defmacro handlers(do: block) do
    handlers =
      block
      |> Macro.expand(__CALLER__)
      |> List.wrap()

    quote bind_quoted: [handlers: handlers] do
      def handlers, do: unquote(handlers)
    end
  end

  @spec new([handler()]) :: %{String.t() => handler()}
  def new(handlers) when is_list(handlers) do
    Map.new(handlers, fn handler -> {handler.intent_id(), handler} end)
  end

  @spec lookup(term(), String.t()) :: {:ok, handler()} | {:error, Error.t()}
  def lookup(router, intent_id) do
    lookup_handler(router, intent_id)
  end

  @spec dispatch(String.t(), map(), Context.t(), term(), keyword()) ::
          {:ok, map()} | {:error, Error.t() | term()}
  def dispatch(intent_id, params, %Context{} = context, router, opts \\ []) do
    with {:ok, handler} <- lookup(router, intent_id) do
      dispatch_handler(handler, params, context, router, opts)
    end
  end

  defp dispatch_handler(handler, params, context, router, opts) do
    cond do
      function_exported?(handler, :delegated_task, 0) and not is_nil(handler.delegated_task()) ->
        orchestrator_opts =
          opts
          |> Keyword.put_new(:orchestrator, orchestrator_module(router))

        Orchestration.run_from_handler(handler, params, context, orchestrator_opts)

      function_exported?(handler, :handle, 2) ->
        handler.handle(params, context)
        |> normalize_handler_result(context, handler)

      true ->
        {:error,
         Error.new(:handler_error, "handler #{inspect(handler)} does not implement handle/2")}
    end
  end

  defp lookup_handler(router, intent_id) when is_map(router) do
    case Map.get(router, intent_id) do
      nil -> {:error, Error.from_reason({:missing_intent, intent_id})}
      handler -> {:ok, handler}
    end
  end

  defp lookup_handler(router, intent_id) when is_atom(router) do
    router
    |> handlers_for_router()
    |> new()
    |> lookup_handler(intent_id)
  end

  defp handlers_for_router(router) do
    if function_exported?(router, :handlers, 0), do: router.handlers(), else: []
  end

  defp orchestrator_module(router) when is_atom(router) do
    if function_exported?(router, :orchestrator, 0), do: router.orchestrator(), else: nil
  end

  defp orchestrator_module(_), do: nil

  defp normalize_handler_result({:ok, result}, context, handler) when is_map(result) do
    {:ok, Response.ok(result, metadata_opts(context, handler))}
  end

  defp normalize_handler_result({:error, reason}, _context, _handler) do
    {:error, Error.from_reason(reason)}
  end

  defp normalize_handler_result(other, _context, _handler), do: {:error, Error.from_reason(other)}

  defp metadata_opts(%Context{} = context, handler) do
    [
      request_id: context.payload.request_id,
      intent_id: context.payload.intent_id,
      handler: handler
    ]
  end
end
