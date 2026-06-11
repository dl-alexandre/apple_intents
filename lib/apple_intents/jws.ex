defmodule AppleIntents.JWS do
  @moduledoc """
  Verifies Apple-signed JWS payloads for App Intents fulfillment webhooks.
  """

  alias AppleIntents.Config
  alias AppleIntents.Error

  @default_root_cert_path Application.app_dir(
                            :apple_intents,
                            "priv/certs/AppleRootCA-G3.cer"
                          )

  @type claims :: map()

  @spec verify(String.t(), keyword()) :: {:ok, claims()} | {:error, Error.t()}
  def verify(compact_jws, opts \\ []) when is_binary(compact_jws) do
    config = Config.load(opts)
    root_cert = config.apple_root_ca || default_root_cert()

    with {:ok, header} <- peek_header(compact_jws),
         :ok <- validate_algorithm(header),
         {:ok, cert_chain} <- extract_cert_chain(header),
         :ok <- validate_certificate_chain(cert_chain, root_cert),
         {:ok, claims} <- verify_signature(compact_jws, cert_chain) do
      {:ok, claims}
    else
      {:error, reason} -> {:error, Error.from_reason(reason)}
    end
  end

  @spec extract_compact(term()) :: {:ok, String.t()} | {:error, Error.t()}
  def extract_compact(body) when is_binary(body) do
    trimmed = String.trim(body)

    cond do
      String.starts_with?(trimmed, "Bearer ") ->
        {:ok, String.trim_leading(trimmed, "Bearer ")}

      String.starts_with?(trimmed, "{") ->
        decode_envelope(trimmed)

      jws?(trimmed) ->
        {:ok, trimmed}

      true ->
        decode_envelope(trimmed)
    end
  end

  def extract_compact(_),
    do: {:error, Error.new(:invalid_payload, "body must be a binary string")}

  defp decode_envelope(trimmed) do
    case Jason.decode(trimmed) do
      {:ok, %{"signedPayload" => signed}} when is_binary(signed) ->
        {:ok, signed}

      {:ok, %{"payload" => signed}} when is_binary(signed) ->
        {:ok, signed}

      _ ->
        {:error, Error.new(:invalid_payload, "body is not a recognized JWS envelope")}
    end
  end

  defp peek_header(compact_jws) do
    case JOSE.JWS.peek_protected(compact_jws) do
      protected when is_binary(protected) ->
        case Jason.decode(protected) do
          {:ok, header} -> {:ok, header}
          {:error, reason} -> {:error, {:invalid_jws, {:invalid_header_json, reason}}}
        end

      _ ->
        {:error, {:invalid_jws, :missing_protected_header}}
    end
  end

  defp validate_algorithm(%{"alg" => "ES256"}), do: :ok
  defp validate_algorithm(%{"alg" => alg}), do: {:error, {:invalid_algorithm, alg}}
  defp validate_algorithm(_), do: {:error, {:invalid_algorithm, nil}}

  defp extract_cert_chain(%{"x5c" => [_ | _] = chain}) do
    {:ok, Enum.map(chain, &Base.decode64!/1)}
  rescue
    _ -> {:error, {:invalid_certificate_chain, :invalid_base64}}
  end

  defp extract_cert_chain(_), do: {:error, {:invalid_certificate_chain, :missing_x5c}}

  defp validate_certificate_chain(chain, trusted_root) when is_list(chain) and chain != [] do
    cert_path = Enum.reject(chain, &(&1 == trusted_root))

    if cert_path != [] and valid_chain?(cert_path, trusted_root) do
      :ok
    else
      {:error, {:invalid_certificate_chain, :untrusted_or_invalid_chain}}
    end
  end

  defp validate_certificate_chain(_, _), do: {:error, {:invalid_certificate_chain, :too_short}}

  defp valid_chain?(cert_path, trusted_root) do
    case :public_key.pkix_path_validation(trusted_root, cert_path, []) do
      {:ok, _} -> true
      {:error, _} -> false
    end
  end

  defp verify_signature(compact_jws, [leaf | _]) do
    jwk =
      leaf
      |> X509.Certificate.from_der!()
      |> X509.Certificate.public_key()
      |> JOSE.JWK.from_key()

    case JOSE.JWT.verify(jwk, compact_jws) do
      {true, %JOSE.JWT{fields: claims}, _jws} ->
        {:ok, claims}

      {false, _jwt, _jws} ->
        {:error, {:invalid_jws, :invalid_signature}}

      {:error, reason} ->
        {:error, {:invalid_jws, reason}}
    end
  rescue
    error -> {:error, {:invalid_jws, Exception.message(error)}}
  end

  defp default_root_cert do
    case File.read(@default_root_cert_path) do
      {:ok, cert} -> cert
      {:error, _} -> raise "missing Apple root CA at #{@default_root_cert_path}"
    end
  end

  defp jws?(value) do
    parts = String.split(value, ".")
    length(parts) == 3 and Enum.all?(parts, &(byte_size(&1) > 0))
  end
end
