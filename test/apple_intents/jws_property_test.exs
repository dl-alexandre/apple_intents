defmodule AppleIntents.JWSPropertyTest do
  use ExUnit.Case, async: false
  use ExUnitProperties

  alias AppleIntents.JWS
  alias AppleIntents.Test.JWSFactory

  setup do
    {root_cert, root_key} = JWSFactory.trusted_ca()
    root_der = X509.Certificate.to_der(root_cert)

    {:ok, root_cert: root_cert, root_key: root_key, root_der: root_der}
  end

  property "verify/2 round-trips signed claims", %{
    root_cert: root_cert,
    root_key: root_key,
    root_der: root_der
  } do
    check all(
            intent_id <- string(:alphanumeric, min_length: 1, max_length: 32),
            request_id <- string(:alphanumeric, min_length: 1, max_length: 32),
            user_id <- string(:alphanumeric, min_length: 1, max_length: 32),
            query <- string(:printable, min_length: 0, max_length: 64)
          ) do
      claims = %{
        "intentId" => intent_id,
        "requestId" => request_id,
        "userId" => user_id,
        "parameters" => %{"query" => query}
      }

      compact = JWSFactory.sign(claims, root_cert, root_key)

      assert {:ok, verified} = JWS.verify(compact, apple_root_ca: root_der)
      assert verified["intentId"] == intent_id
      assert verified["requestId"] == request_id
      assert verified["userId"] == user_id
      assert verified["parameters"]["query"] == query
    end
  end

  property "verify/2 rejects tampered payload segments", %{
    root_cert: root_cert,
    root_key: root_key,
    root_der: root_der
  } do
    check all(suffix <- string(:alphanumeric, min_length: 1, max_length: 8)) do
      claims = %{"intentId" => "OrganizePhotos", "parameters" => %{}}
      compact = JWSFactory.sign(claims, root_cert, root_key)
      [header, payload, signature] = String.split(compact, ".")
      tampered = Enum.join([header, payload <> suffix, signature], ".")

      assert {:error, %AppleIntents.Error{code: :invalid_signature}} =
               JWS.verify(tampered, apple_root_ca: root_der)
    end
  end

  property "extract_compact/1 accepts bearer, raw jws, and json envelopes", %{
    root_cert: root_cert,
    root_key: root_key
  } do
    check all(_ <- integer()) do
      claims = %{"intentId" => "OrganizePhotos", "parameters" => %{}}
      compact = JWSFactory.sign(claims, root_cert, root_key)

      assert {:ok, ^compact} = JWS.extract_compact("Bearer #{compact}")
      assert {:ok, ^compact} = JWS.extract_compact(compact)

      assert {:ok, ^compact} =
               JWS.extract_compact(Jason.encode!(%{"signedPayload" => compact}))

      assert {:ok, ^compact} =
               JWS.extract_compact(Jason.encode!(%{"payload" => compact}))
    end
  end

  property "extract_compact/1 rejects non-jws garbage" do
    check all(garbage <- string(:printable, min_length: 1, max_length: 32)) do
      if jws_like?(garbage) or String.starts_with?(garbage, "{") do
        :ok
      else
        assert {:error, %AppleIntents.Error{code: :invalid_payload}} =
                 JWS.extract_compact(garbage)
      end
    end
  end

  defp jws_like?(value) do
    parts = String.split(value, ".")
    length(parts) == 3 and Enum.all?(parts, &(byte_size(&1) > 0))
  end
end
