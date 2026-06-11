defmodule AppleIntents.Schema do
  @moduledoc """
  JSON-schema style descriptions for agent tooling.
  """

  @spec fulfillment_request() :: map()
  def fulfillment_request do
    %{
      "type" => "object",
      "required" => ["intentId", "parameters"],
      "properties" => %{
        "intentId" => %{"type" => "string"},
        "intentName" => %{"type" => "string"},
        "bundleId" => %{"type" => "string"},
        "requestId" => %{"type" => "string"},
        "userId" => %{"type" => "string"},
        "parameters" => %{"type" => "object"}
      }
    }
  end

  @spec fulfillment_response() :: map()
  def fulfillment_response do
    %{
      "type" => "object",
      "required" => ["status"],
      "properties" => %{
        "status" => %{"enum" => ["success", "error", "dry_run", "approval_required"]},
        "result" => %{"type" => "object"},
        "preview" => %{"type" => "object"},
        "approval" => %{"type" => "object"},
        "error" => %{"type" => "object"}
      }
    }
  end
end
