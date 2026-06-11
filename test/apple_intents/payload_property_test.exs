defmodule AppleIntents.PayloadPropertyTest do
  use ExUnit.Case, async: true
  use ExUnitProperties

  alias AppleIntents.Payload

  @intent_keys ["intentId", "intent_id", "intent"]
  @param_keys ["parameters", "params", "intentParameters"]

  property "from_claims/1 resolves intent id aliases" do
    check all(
            intent_id <- string(:alphanumeric, min_length: 1, max_length: 32),
            key <- one_of(Enum.map(@intent_keys, &constant/1))
          ) do
      assert {:ok, %Payload{intent_id: ^intent_id}} =
               Payload.from_claims(%{key => intent_id, "parameters" => %{}})
    end
  end

  property "from_claims/1 preserves ancillary claim fields" do
    check all(
            intent_id <- string(:alphanumeric, min_length: 1, max_length: 32),
            request_id <- string(:alphanumeric, min_length: 1, max_length: 32),
            user_id <- string(:alphanumeric, min_length: 1, max_length: 32),
            bundle_id <- string(:alphanumeric, min_length: 1, max_length: 32)
          ) do
      claims = %{
        "intentId" => intent_id,
        "requestId" => request_id,
        "userId" => user_id,
        "bundleId" => bundle_id,
        "parameters" => %{}
      }

      assert {:ok, payload} = Payload.from_claims(claims)
      assert payload.intent_id == intent_id
      assert payload.request_id == request_id
      assert payload.user_id == user_id
      assert payload.bundle_id == bundle_id
      assert payload.raw == claims
    end
  end

  property "from_claims/1 normalizes parameter containers and keys" do
    check all(
            key <- one_of(Enum.map(@param_keys, &constant/1)),
            param_key <- string(:alphanumeric, min_length: 1, max_length: 16),
            param_value <- string(:printable, min_length: 0, max_length: 32)
          ) do
      assert {:ok, %Payload{parameters: parameters}} =
               Payload.from_claims(%{
                 "intentId" => "OrganizePhotos",
                 key => %{param_key => param_value}
               })

      assert parameters[param_key] == param_value
    end
  end

  property "from_claims/1 rejects missing intent id" do
    check all(_ <- map_of(string(:printable), string(:printable))) do
      assert {:error, {:invalid_payload, :missing_intent_id}} =
               Payload.from_claims(%{"parameters" => %{}})
    end
  end
end
