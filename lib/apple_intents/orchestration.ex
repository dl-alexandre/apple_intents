defmodule AppleIntents.Orchestration do
  @moduledoc """
  Framework-agnostic delegation for intent handlers.
  """

  alias AppleIntents.Context
  alias AppleIntents.Error
  alias AppleIntents.Response

  @type task_ref :: module() | String.t()

  @doc """
  Run a delegated task through the configured orchestrator.
  """
  @spec run(task_ref(), map(), Context.t(), keyword()) ::
          {:ok, map()} | {:error, Error.t() | term()}
  def run(task, params, %Context{dry_run: true} = context, opts) do
    {:ok,
     Response.dry_run(
       %{
         "task" => task_name(task),
         "parameters" => params,
         "intent_id" => context.payload.intent_id,
         "request_id" => context.payload.request_id
       },
       metadata_opts(context, opts)
     )}
  end

  def run(task, params, %Context{approved: false} = context, opts) do
    if Keyword.get(opts, :require_approval, false) do
      {:ok,
       Response.approval_required(
         %{
           "task" => task_name(task),
           "parameters" => params,
           "intent_id" => context.payload.intent_id,
           "request_id" => context.payload.request_id,
           "message" => "Human approval required before execution"
         },
         metadata_opts(context, opts)
       )}
    else
      execute(task, params, context, opts)
    end
  end

  def run(task, params, %Context{} = context, opts) do
    execute(task, params, context, opts)
  end

  @doc "Run delegation configured on an intent handler module."
  @spec run_from_handler(module(), map(), Context.t(), keyword()) ::
          {:ok, map()} | {:error, Error.t() | term()}
  def run_from_handler(handler, params, %Context{} = context, opts \\ []) do
    task = delegated_task(handler)

    if is_nil(task) do
      {:error, Error.new(:handler_error, "handler does not define delegated_task/0")}
    else
      opts =
        opts
        |> Keyword.put(:require_approval, require_approval?(handler))
        |> Keyword.put_new(:orchestrator, resolve_orchestrator(opts, context))

      run(task, params, context, opts)
    end
  end

  defp execute(task, params, %Context{} = context, opts) do
    orchestrator = resolve_orchestrator(opts, context)

    if is_nil(orchestrator) do
      {:error, Error.new(:configuration, "no orchestrator configured")}
    else
      orchestrator.run(task, params, context, opts)
      |> normalize_orchestrator_result()
    end
  end

  defp normalize_orchestrator_result({:ok, result}) when is_map(result),
    do: {:ok, Response.ok(result)}

  defp normalize_orchestrator_result({:error, %Error{} = error}), do: {:error, error}
  defp normalize_orchestrator_result({:error, reason}), do: {:error, Error.from_reason(reason)}
  defp normalize_orchestrator_result(other), do: {:error, Error.from_reason(other)}

  defp resolve_orchestrator(opts, %Context{config: config}) do
    Keyword.get(opts, :orchestrator) || config.orchestrator
  end

  defp delegated_task(handler) do
    if function_exported?(handler, :delegated_task, 0), do: handler.delegated_task(), else: nil
  end

  defp require_approval?(handler) do
    if function_exported?(handler, :require_approval?, 0),
      do: handler.require_approval?(),
      else: false
  end

  defp task_name(task) when is_atom(task), do: Atom.to_string(task)
  defp task_name(task) when is_binary(task), do: task

  defp metadata_opts(%Context{} = context, opts) do
    [
      request_id: context.payload.request_id,
      intent_id: context.payload.intent_id
    ] ++ opts
  end
end
