defmodule AppleIntents.FulfillmentTest do
  use ExUnit.Case, async: true

  alias AppleIntents.Fulfillment
  alias AppleIntents.Test.JWSFactory

  defmodule EchoIntent do
    use AppleIntents.Intent, intent: "Echo"

    @impl true
    def handle(params, _context), do: {:ok, params}
  end

  defmodule EchoRouter do
    use AppleIntents.Router

    handlers do
      [EchoIntent]
    end
  end

  setup do
    {root_cert, root_key} = JWSFactory.trusted_ca()
    root_der = X509.Certificate.to_der(root_cert)

    claims = %{
      "intentId" => "Echo",
      "requestId" => "req_1",
      "parameters" => %{"message" => "hello"}
    }

    compact = JWSFactory.sign(claims, root_cert, root_key)

    {:ok, compact: compact, root_der: root_der}
  end

  test "verify_and_handle/3 dispatches to router handlers", %{
    compact: compact,
    root_der: root_der
  } do
    assert {:ok, %{"status" => "success", "result" => %{"message" => "hello"}}} =
             Fulfillment.verify_and_handle(compact, EchoRouter, apple_root_ca: root_der)
  end

  test "verify_only/2 returns parsed payload", %{compact: compact, root_der: root_der} do
    assert {:ok, payload} = Fulfillment.verify_only(compact, apple_root_ca: root_der)
    assert payload.intent_id == "Echo"
  end
end
