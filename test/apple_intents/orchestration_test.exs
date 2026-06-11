defmodule AppleIntents.OrchestrationTest do
  use ExUnit.Case, async: true

  alias AppleIntents.{Context, Orchestration, Payload}
  alias AppleIntents.Test.FakeOrchestrator

  defmodule PhotoIntent do
    use AppleIntents.Intent, intent: "OrganizePhotos"
    def delegated_task, do: "organize_photos"
  end

  defmodule ApprovalIntent do
    use AppleIntents.Intent, intent: "DeletePhotos"
    def delegated_task, do: "delete_photos"
    def require_approval?, do: true
  end

  defmodule IntentRouter do
    use AppleIntents.Router
    def orchestrator, do: AppleIntents.Test.FakeOrchestrator

    handlers do
      [PhotoIntent, ApprovalIntent]
    end
  end

  defp context(opts \\ []) do
    {:ok, payload} =
      Payload.from_claims(%{
        "intentId" => "OrganizePhotos",
        "requestId" => "req_1",
        "parameters" => %{"query" => "family"}
      })

    Context.build(payload, opts)
  end

  test "dry-run returns preview without orchestrator execution" do
    ctx = context(dry_run: true)

    assert {:ok, %{"status" => "dry_run", "preview" => preview}} =
             Orchestration.run_from_handler(PhotoIntent, %{"query" => "family"}, ctx,
               orchestrator: FakeOrchestrator
             )

    assert preview["task"] == "organize_photos"
  end

  test "approval gate blocks execution until approved" do
    ctx = context()

    assert {:ok, %{"status" => "approval_required"}} =
             Orchestration.run_from_handler(ApprovalIntent, %{}, ctx,
               orchestrator: FakeOrchestrator
             )
  end

  test "approved delegated tasks run through orchestrator" do
    ctx = context(approved: true)

    assert {:ok, %{"status" => "success", "result" => result}} =
             Orchestration.run_from_handler(PhotoIntent, %{"query" => "family"}, ctx,
               orchestrator: FakeOrchestrator
             )

    assert result["orchestrated"]
  end
end
