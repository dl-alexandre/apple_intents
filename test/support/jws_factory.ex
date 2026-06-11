defmodule AppleIntents.Test.JWSFactory do
  @moduledoc false

  @ca_key {__MODULE__, :ca}

  @doc "Create a trusted root CA for tests (cached)."
  @spec trusted_ca() :: {X509.Certificate.t(), X509.PrivateKey.t()}
  def trusted_ca do
    case :persistent_term.get(@ca_key, :missing) do
      :missing ->
        key = X509.PrivateKey.new_ec(:secp256r1)
        cert = X509.Certificate.self_signed(key, "/CN=Apple Test Root CA", template: :root_ca)
        pair = {cert, key}
        :persistent_term.put(@ca_key, pair)
        pair

      pair ->
        pair
    end
  end

  @doc "Build a signed ES256 JWS with an x5c chain rooted at `root_cert`."
  @spec sign(map(), X509.Certificate.t(), X509.PrivateKey.t()) :: String.t()
  def sign(claims, root_cert, root_key) do
    {leaf_key, x5c} = signing_material(root_cert, root_key)
    payload_json = Jason.encode!(claims)
    protected_json = Jason.encode!(%{"alg" => "ES256", "x5c" => x5c})
    protected_b64 = base64url(protected_json)
    payload_b64 = base64url(payload_json)
    signing_input = protected_b64 <> "." <> payload_b64

    signature_b64 =
      signing_input
      |> :public_key.sign(:sha256, leaf_key)
      |> der_signature_to_raw()
      |> base64url()

    Enum.join([protected_b64, payload_b64, signature_b64], ".")
  end

  defp der_signature_to_raw(der_signature) do
    {:"ECDSA-Sig-Value", r, s} =
      :public_key.der_decode(:"ECDSA-Sig-Value", der_signature)

    pad32(:binary.encode_unsigned(r)) <> pad32(:binary.encode_unsigned(s))
  end

  defp base64url(bin), do: Base.url_encode64(bin, padding: false)

  defp pad32(bin) when byte_size(bin) >= 32, do: bin
  defp pad32(bin), do: :binary.copy(<<0>>, 32 - byte_size(bin)) <> bin

  defp signing_material(root_cert, root_key) do
    cache_key = {__MODULE__, :chain, 2, :erlang.phash2({root_cert, root_key})}

    case :persistent_term.get(cache_key, :missing) do
      :missing ->
        material = build_signing_material(root_cert, root_key)
        :persistent_term.put(cache_key, material)
        material

      material ->
        material
    end
  end

  defp build_signing_material(root_cert, root_key) do
    leaf_key = X509.PrivateKey.new_ec(:secp256r1)
    leaf_public_key = X509.PublicKey.derive(leaf_key)

    leaf_cert =
      X509.Certificate.new(
        leaf_public_key,
        "/CN=Apple Test Leaf",
        root_cert,
        root_key,
        template: :server
      )

    x5c = [
      Base.encode64(X509.Certificate.to_der(leaf_cert)),
      Base.encode64(X509.Certificate.to_der(root_cert))
    ]

    {leaf_key, x5c}
  end
end
