defmodule AppleIntents.Plug do
  @moduledoc """
  Plug for App Intents fulfillment webhooks.
  """

  import Plug.Conn

  alias AppleIntents.Fulfillment

  @behaviour Plug

  def init(opts), do: opts

  def call(conn, opts) do
    router = Keyword.fetch!(opts, :router)
    body = raw_body(conn)

    response =
      body
      |> Fulfillment.verify_and_handle(router, opts)
      |> Fulfillment.encode_response()

    conn
    |> put_resp_content_type("application/json")
    |> send_resp(200, Jason.encode!(response))
  end

  defp raw_body(%Plug.Conn{body_params: %{"signedPayload" => _} = params})
       when map_size(params) > 0 do
    Jason.encode!(params)
  end

  defp raw_body(%Plug.Conn{body_params: body}) when is_map(body) and map_size(body) > 0 do
    Jason.encode!(body)
  end

  defp raw_body(%Plug.Conn{assigns: %{raw_body: body}}) when is_binary(body), do: body
  defp raw_body(_), do: ""
end
