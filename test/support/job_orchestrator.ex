defmodule AppleIntents.Test.JobOrchestrator do
  @moduledoc false

  @behaviour AppleIntents.Orchestrator

  alias AppleIntents.Context

  @impl true
  def run(task, params, %Context{} = context, _opts) do
    job_id = System.unique_integer([:positive])

    :persistent_term.put(job_store_key(job_id), %{
      "task" => task_name(task),
      "parameters" => params,
      "request_id" => context.payload.request_id,
      "intent_id" => context.payload.intent_id
    })

    {:ok, %{"job_id" => job_id}}
  end

  def fetch(job_id), do: :persistent_term.get(job_store_key(job_id), nil)
  def reset!, do: :persistent_term.erase({__MODULE__, :jobs})

  defp job_store_key(job_id), do: {__MODULE__, :job, job_id}

  defp task_name(task) when is_atom(task), do: Atom.to_string(task)
  defp task_name(task) when is_binary(task), do: task
end
