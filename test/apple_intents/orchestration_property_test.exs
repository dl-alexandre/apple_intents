defmodule AppleIntents.OrchestrationPropertyTest do
  use ExUnit.Case, async: false
  use ExUnitProperties

  alias AppleIntents.{Context, Orchestration, Payload}
  alias AppleIntents.Test.{CountingOrchestrator, FakeOrchestrator}

  defmodule PropertyIntent do
    use AppleIntents.Intent, intent: "OrganizePhotos"
    def delegated_task, do: "organize_photos"
  end

  defmodule ApprovalPropertyIntent do
    use AppleIntents.Intent, intent: "DeletePhotos"
    def delegated_task, do: "delete_photos"
    def require_approval?, do: true
  end

  setup do
    CountingOrchestrator.reset!()
    :ok
  end

  property "dry-run never invokes orchestrator run/4" do
    check all(
            query <- string(:printable, min_length: 0, max_length: 32),
            approved <- boolean()
          ) do
      CountingOrchestrator.reset!()
      context = build_context(dry_run: true, approved: approved)

      assert {:ok, %{"status" => "dry_run"}} =
               Orchestration.run_from_handler(PropertyIntent, %{"query" => query}, context,
                 orchestrator: CountingOrchestrator
               )

      assert CountingOrchestrator.calls() == 0
    end
  end

  property "approval gate blocks orchestrator until approved" do
    check all(params <- map_of(string(:alphanumeric), string(:printable))) do
      CountingOrchestrator.reset!()
      context = build_context(approved: false)

      assert {:ok, %{"status" => "approval_required"}} =
               Orchestration.run_from_handler(ApprovalPropertyIntent, params, context,
                 orchestrator: CountingOrchestrator
               )

      assert CountingOrchestrator.calls() == 0
    end
  end

  property "approved execution delegates to orchestrator exactly once" do
    check all(
            query <- string(:printable, min_length: 0, max_length: 32),
            require_approval <- boolean()
          ) do
      CountingOrchestrator.reset!()

      handler =
        if require_approval do
          ApprovalPropertyIntent
        else
          PropertyIntent
        end

      context = build_context(approved: true)

      assert {:ok, %{"status" => "success"}} =
               Orchestration.run_from_handler(handler, %{"query" => query}, context,
                 orchestrator: CountingOrchestrator
               )

      assert CountingOrchestrator.calls() == 1
    end
  end

  property "run/4 dry-run preview includes stable task metadata" do
    check all(task <- string(:alphanumeric, min_length: 1, max_length: 24)) do
      context = build_context(dry_run: true)

      assert {:ok, %{"status" => "dry_run", "preview" => preview}} =
               Orchestration.run(task, %{"q" => "x"}, context, orchestrator: FakeOrchestrator)

      assert preview["task"] == task
      assert preview["intent_id"] == "OrganizePhotos"
      assert is_binary(preview["request_id"])
    end
  end

  defp build_context(overrides \\ []) do
    {:ok, payload} =
      Payload.from_claims(%{
        "intentId" => "OrganizePhotos",
        "requestId" => "req_property",
        "parameters" => %{}
      })

    Context.build(payload, overrides)
  end
end
