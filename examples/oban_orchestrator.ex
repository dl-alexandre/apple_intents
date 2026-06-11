# Example: Oban-backed orchestrator for delegated intents.
#
# Add to your Phoenix app's mix.exs:
#
#     {:oban, "~> 2.17"}
#
# Approval is handled by AppleIntents before the orchestrator runs.
# The initial fulfillment call returns `approval_required` when
# `require_approval?: true`; your approval webhook calls
# `AppleIntents.Fulfillment.approve/3`, which re-dispatches with
# `approved: true` and only then reaches this module.

defmodule MyApp.AppleIntents.ObanOrchestrator do
  @moduledoc """
  Production-ready Oban orchestrator for AppleIntents.

  Demonstrates framework-agnostic delegation: intents declare a task name,
  and this module enqueues background work when execution is approved.
  """

  @behaviour AppleIntents.Orchestrator

  alias AppleIntents.Context

  @impl true
  def run(task, params, %Context{} = context, _opts) do
    args = %{
      "task" => task_name(task),
      "parameters" => params,
      "request_id" => context.payload.request_id,
      "intent_id" => context.payload.intent_id
    }

    {:ok, %{"job_id" => enqueue!(args)}}
  end

  defp enqueue!(args) do
    args
    |> MyApp.AppleIntents.ObanWorker.new()
    |> Oban.insert!()
    |> Map.fetch!(:id)
  end

  defp task_name(task) when is_atom(task), do: Atom.to_string(task)
  defp task_name(task) when is_binary(task), do: task
end

defmodule MyApp.AppleIntents.ObanWorker do
  @moduledoc false

  use Oban.Worker, queue: :apple_intents

  @impl Oban.Worker
  def perform(%Oban.Job{args: %{"task" => task, "parameters" => params}}) do
    # Dispatch to your domain layer, e.g. MyApp.Tasks.run(task, params)
    :ok
  end
end

defmodule MyApp.PhotoIntent do
  use AppleIntents.Intent, intent: "OrganizePhotos"
  use AppleIntents.Delegated, task: "organize_photos", require_approval: true
end

defmodule MyApp.AppleIntents.Router do
  use AppleIntents.Router

  def orchestrator, do: MyApp.AppleIntents.ObanOrchestrator

  handlers do
    [MyApp.PhotoIntent]
  end
end

# Approval webhook (Phoenix router excerpt):
#
#     post "/apple/intents/approve", AppleIntents.ApprovalPlug,
#       init_opts: [router: MyApp.AppleIntents.Router]