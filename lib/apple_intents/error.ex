defmodule AppleIntents.Error do
  @moduledoc """
  Structured errors for App Intents fulfillment.
  """

  defexception [:message, :code, :details]

  @type code ::
          :invalid_signature
          | :invalid_certificate_chain
          | :invalid_algorithm
          | :invalid_payload
          | :missing_intent
          | :handler_error
          | :unauthorized
          | :dry_run
          | :configuration
          | :approval_required

  @type t :: %__MODULE__{
          message: String.t(),
          code: code() | nil,
          details: term()
        }

  @spec new(code(), String.t(), term()) :: t()
  def new(code, message, details \\ nil) do
    %__MODULE__{code: code, message: message, details: details}
  end

  @spec from_reason(term()) :: t()
  def from_reason({:missing_config, field}) do
    new(:configuration, "missing required config: #{inspect(field)}", field)
  end

  def from_reason({:invalid_jws, reason}) do
    new(:invalid_signature, "JWS verification failed", reason)
  end

  def from_reason({:invalid_certificate_chain, reason}) do
    new(:invalid_certificate_chain, "certificate chain validation failed", reason)
  end

  def from_reason({:invalid_algorithm, alg}) do
    new(:invalid_algorithm, "unsupported JWS algorithm: #{inspect(alg)}", alg)
  end

  def from_reason({:invalid_payload, reason}) do
    new(:invalid_payload, "payload could not be parsed", reason)
  end

  def from_reason({:missing_intent, intent}) do
    new(:missing_intent, "no handler registered for intent #{inspect(intent)}", intent)
  end

  def from_reason({:handler_error, reason}) do
    new(:handler_error, "intent handler failed", reason)
  end

  def from_reason(%__MODULE__{} = error), do: error

  def from_reason(reason) do
    new(:handler_error, "unexpected fulfillment error", reason)
  end

  @spec to_response(t()) :: map()
  def to_response(%__MODULE__{code: code, message: message, details: details}) do
    %{
      "status" => "error",
      "error" => %{
        "code" => Atom.to_string(code || :handler_error),
        "message" => message,
        "details" => encode_details(details)
      }
    }
  end

  defp encode_details(nil), do: nil
  defp encode_details(details) when is_map(details), do: details
  defp encode_details(details), do: inspect(details)
end
