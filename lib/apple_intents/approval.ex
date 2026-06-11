defmodule AppleIntents.Approval do
  @moduledoc """
  Parse and validate human-approval webhook parameters.

  Approval callbacks reuse the original `request_id`, `intent_id`, and
  `parameters` from the gated fulfillment response.
  """

  alias AppleIntents.Error

  @type t :: %{
          intent_id: String.t(),
          request_id: String.t(),
          approved: boolean(),
          parameters: map()
        }

  @spec parse(map()) :: {:ok, t()} | {:error, Error.t()}
  def parse(params) when is_map(params) do
    with {:ok, intent_id} <- fetch_string(params, ["intent_id", "intentId"]),
         {:ok, request_id} <- fetch_string(params, ["request_id", "requestId"]),
         {:ok, approved} <- fetch_approved(params) do
      {:ok,
       %{
         intent_id: intent_id,
         request_id: request_id,
         approved: approved,
         parameters: fetch_parameters(params)
       }}
    else
      {:error, reason} -> {:error, Error.from_reason(reason)}
    end
  end

  defp fetch_string(params, keys) do
    case Enum.find_value(keys, &Map.get(params, &1)) do
      value when is_binary(value) and value != "" ->
        {:ok, value}

      _ ->
        {:error, {:invalid_payload, {:missing_field, List.first(keys)}}}
    end
  end

  defp fetch_approved(params) do
    case Map.get(params, "approved") do
      true -> {:ok, true}
      false -> {:ok, false}
      "true" -> {:ok, true}
      "false" -> {:ok, false}
      _ -> {:error, {:invalid_payload, {:invalid_field, "approved"}}}
    end
  end

  defp fetch_parameters(params) do
    case Map.get(params, "parameters", %{}) do
      map when is_map(map) -> normalize_parameters(map)
      _ -> %{}
    end
  end

  defp normalize_parameters(params) do
    Map.new(params, fn
      {key, value} when is_atom(key) -> {Atom.to_string(key), value}
      {key, value} -> {to_string(key), value}
    end)
  end
end
