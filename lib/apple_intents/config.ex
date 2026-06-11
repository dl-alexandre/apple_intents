defmodule AppleIntents.Config do
  @moduledoc """
  Runtime configuration loaded from `config :apple_intents` and per-call options.
  """

  @default_keys_url "https://appleid.apple.com/auth/keys"

  defstruct [
    :team_id,
    :key_id,
    :private_key,
    :private_key_path,
    :apple_public_keys_url,
    :apple_root_ca,
    :bundle_id,
    :orchestrator,
    :dry_run,
    :req_options
  ]

  @type t :: %__MODULE__{
          team_id: String.t() | nil,
          key_id: String.t() | nil,
          private_key: String.t() | nil,
          private_key_path: String.t() | nil,
          apple_public_keys_url: String.t(),
          apple_root_ca: binary() | nil,
          bundle_id: String.t() | nil,
          orchestrator: module() | nil,
          dry_run: boolean(),
          req_options: keyword()
        }

  @spec load(keyword()) :: t()
  def load(opts \\ []) do
    env = Application.get_all_env(:apple_intents)
    merged = Keyword.merge(env, opts)

    %__MODULE__{
      team_id: fetch(merged, :team_id),
      key_id: fetch(merged, :key_id),
      private_key: fetch(merged, :private_key),
      private_key_path: fetch(merged, :private_key_path),
      apple_public_keys_url: Keyword.get(merged, :apple_public_keys_url, @default_keys_url),
      apple_root_ca: Keyword.get(merged, :apple_root_ca),
      bundle_id: fetch(merged, :bundle_id),
      orchestrator: Keyword.get(merged, :orchestrator),
      dry_run: Keyword.get(merged, :dry_run, false),
      req_options: Keyword.get(merged, :req_options, [])
    }
  end

  @spec private_key_pem!(t()) :: String.t()
  def private_key_pem!(%__MODULE__{private_key: pem}) when is_binary(pem) and pem != "", do: pem

  def private_key_pem!(%__MODULE__{private_key_path: path}) when is_binary(path) and path != "" do
    File.read!(path)
  end

  def private_key_pem!(_), do: raise(ArgumentError, "missing :private_key or :private_key_path")

  defp fetch(kw, key) do
    case Keyword.get(kw, key) do
      "" -> nil
      value -> value
    end
  end
end
