defmodule AppleIntents.PublicKeys do
  @moduledoc """
  Fetch and cache Apple public signing keys.
  """

  alias AppleIntents.Config

  @spec fetch(keyword()) :: {:ok, map()} | {:error, term()}
  def fetch(opts \\ []) do
    config = Config.load(opts)

    Req.get(config.apple_public_keys_url, config.req_options)
    |> case do
      {:ok, %{status: 200, body: body}} when is_map(body) -> {:ok, body}
      {:ok, %{status: status}} -> {:error, {:http_error, status}}
      {:error, reason} -> {:error, reason}
    end
  end
end
