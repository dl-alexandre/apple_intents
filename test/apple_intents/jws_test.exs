defmodule AppleIntents.JWSTest do
  use ExUnit.Case, async: true

  alias AppleIntents.JWS
  alias AppleIntents.Test.JWSFactory

  setup do
    {root_cert, root_key} = JWSFactory.trusted_ca()
    root_der = X509.Certificate.to_der(root_cert)

    claims = %{
      "intentId" => "OrganizePhotos",
      "bundleId" => "com.example.app",
      "requestId" => "req_123",
      "parameters" => %{"user_id" => "user_1", "query" => "family photos"}
    }

    compact = JWSFactory.sign(claims, root_cert, root_key)

    {:ok, compact: compact, claims: claims, root_der: root_der}
  end

  test "verify/2 accepts a valid x5c chain", %{
    compact: compact,
    claims: claims,
    root_der: root_der
  } do
    assert {:ok, verified} = JWS.verify(compact, apple_root_ca: root_der)
    assert verified["intentId"] == claims["intentId"]
  end

  test "verify/2 rejects tampered payloads", %{compact: compact, root_der: root_der} do
    [header, payload, signature] = String.split(compact, ".")
    tampered = Enum.join([header, payload <> "x", signature], ".")

    assert {:error, %AppleIntents.Error{code: :invalid_signature}} =
             JWS.verify(tampered, apple_root_ca: root_der)
  end

  test "extract_compact/1 handles bearer, raw jws, and json envelopes", %{compact: compact} do
    assert {:ok, ^compact} = JWS.extract_compact("Bearer #{compact}")
    assert {:ok, ^compact} = JWS.extract_compact(compact)

    assert {:ok, ^compact} =
             JWS.extract_compact(Jason.encode!(%{"signedPayload" => compact}))

    assert {:ok, ^compact} =
             JWS.extract_compact(Jason.encode!(%{"payload" => compact}))
  end
end
