defmodule AppleIntents.DelegatedTest do
  use ExUnit.Case, async: true
  use ExUnitProperties

  import Plug.Test

  alias AppleIntents.{Approval, Fulfillment, Orchestration, Router}
  alias AppleIntents.Test.{FakeOrchestrator, JobOrchestrator}

  defmodule PhotoIntent do
    use AppleIntents.Intent, intent: "OrganizePhotos"
    use AppleIntents.Delegated, task: "organize_photos"
  end

  defmodule ApprovalPhotoIntent do
    use AppleIntents.Intent, intent: "DeletePhotos"
    use AppleIntents.Delegated, task: "delete_photos", require_approval: true
  end

  defmodule IntentRouter do
    use AppleIntents.Router

    def orchestrator, do: AppleIntents.Test.JobOrchestrator

    handlers do
      [PhotoIntent, ApprovalPhotoIntent]
    end
  end

  setup do
    JobOrchestrator.reset!()
    :ok
  end

  test "Delegated macro sets delegated_task/0 and require_approval?/0" do
    assert PhotoIntent.delegated_task() == "organize_photos"
    assert PhotoIntent.require_approval?() == false
    assert ApprovalPhotoIntent.delegated_task() == "delete_photos"
    assert ApprovalPhotoIntent.require_approval?() == true
  end

  test "router dispatches delegated intents through orchestration" do
    context = build_context(intent_id: "OrganizePhotos")

    assert {:ok, %{"status" => "success", "result" => %{"job_id" => job_id}}} =
             Router.dispatch("OrganizePhotos", %{"album" => "family"}, context, IntentRouter)

    assert %{"task" => "organize_photos", "parameters" => %{"album" => "family"}} =
             JobOrchestrator.fetch(job_id)
  end

  test "approval gate blocks orchestrator until approve webhook" do
    context = build_context(intent_id: "DeletePhotos", approved: false)

    assert {:ok, %{"status" => "approval_required", "approval" => approval}} =
             Router.dispatch("DeletePhotos", %{"count" => 3}, context, IntentRouter)

    assert approval["task"] == "delete_photos"
    assert approval["request_id"] == "req_delegate"

    assert {:ok, %{"status" => "success", "result" => %{"job_id" => job_id}}} =
             Fulfillment.approve(
               %{
                 "intent_id" => "DeletePhotos",
                 "request_id" => "req_delegate",
                 "approved" => true,
                 "parameters" => %{"count" => 3}
               },
               IntentRouter
             )

    assert %{"task" => "delete_photos"} = JobOrchestrator.fetch(job_id)
  end

  test "approve/3 returns rejected when approved is false" do
    assert {:ok, %{"status" => "rejected", "approval" => approval}} =
             Fulfillment.approve(
               %{
                 "intent_id" => "DeletePhotos",
                 "request_id" => "req_delegate",
                 "approved" => false,
                 "parameters" => %{}
               },
               IntentRouter
             )

    assert approval["intent_id"] == "DeletePhotos"
  end

  test "ApprovalPlug encodes approve/3 responses" do
    conn =
      :post
      |> conn("/apple/intents/approve", %{
        "intent_id" => "DeletePhotos",
        "request_id" => "req_delegate",
        "approved" => true,
        "parameters" => %{"count" => 1}
      })
      |> AppleIntents.ApprovalPlug.call(router: IntentRouter)

    assert conn.status == 200
    assert %{"status" => "success", "result" => %{"job_id" => _}} = Jason.decode!(conn.resp_body)
  end

  property "Delegated macro preserves task name across generated params" do
    check all(
            query <- string(:printable, min_length: 0, max_length: 24),
            require_approval <- boolean()
          ) do
      handler =
        if require_approval do
          ApprovalPhotoIntent
        else
          PhotoIntent
        end

      context =
        build_context(
          intent_id: handler.intent_id(),
          approved: not require_approval
        )

      result =
        Orchestration.run_from_handler(handler, %{"query" => query}, context,
          orchestrator: FakeOrchestrator
        )

      if require_approval do
        assert {:ok, %{"status" => "approval_required", "approval" => approval}} = result
        assert approval["task"] == handler.delegated_task()
      else
        assert {:ok, %{"status" => "success"}} = result
      end
    end
  end

  property "Approval.parse/1 accepts intentId and requestId aliases" do
    check all(
            intent_id <- string(:alphanumeric, min_length: 1, max_length: 16),
            request_id <- string(:alphanumeric, min_length: 1, max_length: 16),
            approved <- boolean()
          ) do
      assert {:ok, parsed} =
               Approval.parse(%{
                 "intentId" => intent_id,
                 "requestId" => request_id,
                 "approved" => approved,
                 "parameters" => %{"q" => "x"}
               })

      assert parsed.intent_id == intent_id
      assert parsed.request_id == request_id
      assert parsed.approved == approved
    end
  end

  defp build_context(overrides \\ []) do
    intent_id = Keyword.get(overrides, :intent_id, "OrganizePhotos")
    approved = Keyword.get(overrides, :approved, false)

    {:ok, payload} =
      AppleIntents.Payload.from_claims(%{
        "intentId" => intent_id,
        "requestId" => "req_delegate",
        "parameters" => %{}
      })

    AppleIntents.Context.build(payload, approved: approved)
  end
end
