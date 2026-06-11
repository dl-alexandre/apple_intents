defmodule AppleIntents.PayloadTest do
  use ExUnit.Case, async: true

  alias AppleIntents.Payload

  test "from_claims/1 aliases intent id keys" do
    for key <- ["intentId", "intent_id", "intent"] do
      assert {:ok, %Payload{intent_id: "OrganizePhotos"}} =
               Payload.from_claims(%{key => "OrganizePhotos", "parameters" => %{}})
    end
  end

  test "from_claims/1 normalizes parameter keys" do
    assert {:ok, %Payload{parameters: %{"query" => "photos"}}} =
             Payload.from_claims(%{
               "intentId" => "OrganizePhotos",
               "params" => %{query: "photos"}
             })
  end
end
