defmodule AppleIntents.HTTPTest do
  use ExUnit.Case, async: true

  alias AppleIntents.HTTP

  defmodule StaticIntent do
    use AppleIntents.Intent, intent: "Ping"

    @impl true
    def handle(_params, _context), do: {:ok, %{"pong" => true}}
  end

  test "handle_request/3 returns encoded response map" do
    response = HTTP.handle_request("not-a-jws", StaticIntent)

    assert %{"status" => "error"} = response
  end
end
