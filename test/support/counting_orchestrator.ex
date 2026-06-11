defmodule AppleIntents.Test.CountingOrchestrator do
  @moduledoc false

  @behaviour AppleIntents.Orchestrator

  alias AppleIntents.Context

  @impl true
  def run(task, params, %Context{} = context, _opts) do
    :persistent_term.put({__MODULE__, :calls}, calls() + 1)

    {:ok,
     %{
       "task" => task_name(task),
       "parameters" => params,
       "request_id" => context.payload.request_id,
       "intent_id" => context.payload.intent_id,
       "orchestrated" => true
     }}
  end

  def reset!, do: :persistent_term.put({__MODULE__, :calls}, 0)
  def calls, do: :persistent_term.get({__MODULE__, :calls}, 0)

  defp task_name(task) when is_atom(task), do: Atom.to_string(task)
  defp task_name(task) when is_binary(task), do: task
end
