defmodule AppleIntents.Privacy do
  @moduledoc """
  Server-side privacy manifest helpers for Apple deferred fulfillment.

  Generates and validates fragments for `PrivacyInfo.xcprivacy` cross-reference.
  """

  @data_categories ~w(
    user_id device_context image_metadata location
    contact_info health fitness photos
  )

  @doc """
  Generates a privacy manifest fragment for an intent handler module.

  ## Options

    * `:categories` — declared data categories (atoms or strings)

  """
  @spec manifest(module(), keyword()) :: map()
  def manifest(intent, opts \\ []) when is_atom(intent) do
    categories = Keyword.get(opts, :categories, [])

    %{
      "NSPrivacyCollectedDataTypes" => [
        %{
          "NSPrivacyCollectedDataType" => "NSPrivacyCollectedDataTypeUserID",
          "NSPrivacyCollectedDataTypePurposes" => [
            "NSPrivacyCollectedDataTypePurposeAppFunctionality"
          ],
          "NSPrivacyCollectedDataTypeLinked" => false,
          "NSPrivacyCollectedDataTypeTracking" => false
        }
      ],
      "NSPrivacyAccessedAPIs" => [],
      "intent" => intent_id(intent),
      "data_categories" => Enum.map(categories, &to_string/1)
    }
  end

  @doc """
  Validates a manifest against Apple's expected shape.
  """
  @spec validate(map()) :: :ok | {:error, String.t()}
  def validate(manifest) when is_map(manifest) do
    with :ok <- check_required_keys(manifest) do
      validate_categories(manifest["data_categories"] || [])
    end
  end

  @doc """
  JSON export for docs and agents.
  """
  @spec to_json(module(), keyword()) :: String.t()
  def to_json(intent, opts \\ []) when is_atom(intent) do
    intent
    |> manifest(opts)
    |> Jason.encode!()
  end

  defp intent_id(intent) do
    if function_exported?(intent, :intent_id, 0) do
      intent.intent_id()
    else
      Atom.to_string(intent)
    end
  end

  defp check_required_keys(manifest) do
    required = ["NSPrivacyCollectedDataTypes", "intent"]
    missing = required -- Map.keys(manifest)

    if missing == [] do
      :ok
    else
      {:error, "missing keys: #{inspect(missing)}"}
    end
  end

  defp validate_categories(categories) when is_list(categories) do
    invalid = Enum.reject(categories, &(&1 in @data_categories))

    if invalid == [] do
      :ok
    else
      {:error, "invalid categories: #{inspect(invalid)}"}
    end
  end

  defp validate_categories(_), do: {:error, "invalid categories: must be a list"}
end
