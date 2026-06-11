defmodule AppleIntents.Payload do
  @moduledoc """
  Typed representation of a verified App Intents fulfillment request.
  """

  @enforce_keys [:intent_id, :parameters, :raw]
  defstruct [
    :intent_id,
    :intent_name,
    :bundle_id,
    :request_id,
    :user_id,
    :issued_at,
    :expires_at,
    parameters: %{},
    metadata: %{},
    raw: %{}
  ]

  @type t :: %__MODULE__{
          intent_id: String.t(),
          intent_name: String.t() | nil,
          bundle_id: String.t() | nil,
          request_id: String.t() | nil,
          user_id: String.t() | nil,
          issued_at: DateTime.t() | nil,
          expires_at: DateTime.t() | nil,
          parameters: map(),
          metadata: map(),
          raw: map()
        }

  @spec from_claims(map()) :: {:ok, t()} | {:error, {:invalid_payload, term()}}
  def from_claims(claims) when is_map(claims) do
    with {:ok, intent_id} <- require_intent_id(claims),
         {:ok, parameters} <- extract_parameters(claims) do
      {:ok,
       %__MODULE__{
         intent_id: intent_id,
         intent_name: fetch_string(claims, ["intentName", "intent_name"]),
         bundle_id: fetch_string(claims, ["bundleId", "bundle_id", "aud"]),
         request_id: fetch_string(claims, ["requestId", "request_id", "jti"]),
         user_id: fetch_string(claims, ["userId", "user_id", "sub"]),
         issued_at: fetch_datetime(claims, ["iat"]),
         expires_at: fetch_datetime(claims, ["exp"]),
         parameters: parameters,
         metadata: fetch_map(claims, ["metadata"]) || %{},
         raw: claims
       }}
    end
  end

  @spec atom_params(t()) :: map()
  def atom_params(%__MODULE__{parameters: params}) do
    for {key, value} <- params, into: %{} do
      {String.to_existing_atom(key), value}
    end
  rescue
    ArgumentError ->
      for {key, value} <- params, into: %{} do
        {String.to_atom(key), value}
      end
  end

  defp require_intent_id(claims) do
    case fetch_string(claims, ["intentId", "intent_id", "intent"]) do
      nil -> {:error, {:invalid_payload, :missing_intent_id}}
      intent_id -> {:ok, intent_id}
    end
  end

  defp extract_parameters(claims) do
    params =
      claims
      |> fetch_map(["parameters", "params", "intentParameters"])
      |> normalize_parameters()

    {:ok, params}
  end

  defp normalize_parameters(nil), do: %{}

  defp normalize_parameters(params) when is_map(params) do
    Map.new(params, fn
      {key, value} when is_atom(key) -> {Atom.to_string(key), value}
      {key, value} -> {to_string(key), value}
    end)
  end

  defp normalize_parameters(_), do: %{}

  defp fetch_string(map, keys) do
    Enum.find_value(keys, fn key ->
      case Map.get(map, key) do
        value when is_binary(value) and value != "" -> value
        _ -> nil
      end
    end)
  end

  defp fetch_map(map, keys) do
    Enum.find_value(keys, fn key ->
      case Map.get(map, key) do
        value when is_map(value) -> value
        _ -> nil
      end
    end)
  end

  defp fetch_datetime(map, [key]) do
    case Map.get(map, key) do
      value when is_integer(value) -> DateTime.from_unix!(value)
      _ -> nil
    end
  end
end
