defmodule AppleIntents.ApprovalPlug do
  @moduledoc """
  Plug for human-approval callbacks on delegated intents.

      plug AppleIntents.ApprovalPlug, router: MyApp.AppleIntents.Router
  """

  import Plug.Conn

  alias AppleIntents.Fulfillment

  @behaviour Plug

  @impl true
  def init(opts), do: opts

  @impl true
  def call(conn, opts) do
    router = Keyword.fetch!(opts, :router)
    params = approval_params(conn)

    response =
      params
      |> Fulfillment.approve(router, opts)
      |> Fulfillment.encode_response()

    status =
      case response do
        %{"status" => "error"} -> 400
        _ -> 200
      end

    conn
    |> put_resp_content_type("application/json")
    |> send_resp(status, Jason.encode!(response))
  end

  defp approval_params(%Plug.Conn{body_params: body}) when is_map(body) and map_size(body) > 0 do
    stringify_keys(body)
  end

  defp approval_params(%Plug.Conn{params: params}) when is_map(params), do: stringify_keys(params)
  defp approval_params(_), do: %{}

  defp stringify_keys(map) when is_map(map) do
    Map.new(map, fn
      {key, value} when is_atom(key) -> {Atom.to_string(key), stringify_keys(value)}
      {key, value} when is_map(value) -> {key, stringify_keys(value)}
      {key, value} -> {to_string(key), value}
    end)
  end

  defp stringify_keys(value), do: value
end
