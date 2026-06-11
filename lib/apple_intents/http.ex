defmodule AppleIntents.HTTP do
  @moduledoc """
  HTTP helpers for fulfillment endpoints outside Plug pipelines.
  """

  alias AppleIntents.Fulfillment

  @spec handle_request(term(), term(), keyword()) :: Plug.Conn.t() | map()
  def handle_request(body, router, opts \\ []) do
    body
    |> Fulfillment.verify_and_handle(router, opts)
    |> Fulfillment.encode_response()
  end
end
