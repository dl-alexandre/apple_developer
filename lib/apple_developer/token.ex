defmodule AppleDeveloper.Token do
  @moduledoc """
  App Store Connect API token generation.

  The App Store Connect API uses a JWT signed with your private key (ES256).
  The JWT contains:
  - `iss`: Issuer ID (from App Store Connect)
  - `kid`: Key ID
  - `iat`: Issued at timestamp
  - `exp`: Expiration timestamp
  - `aud`: Audience ("appstoreconnect-v1")

  This JWT is used directly as the Bearer token in API requests.
  """

  alias AppleDeveloper.Config

  @type jwt :: String.t()

  @doc "Build and sign the App Store Connect API JWT (ES256)."
  @spec generate_jwt(keyword()) :: {:ok, jwt} | {:error, term()}
  def generate_jwt(opts \\ []) do
    config = Config.load(opts)
    now = System.system_time(:second)

    with {:ok, issuer_id} <- require_field(config.issuer_id, :issuer_id),
         {:ok, key_id} <- require_field(config.key_id, :key_id) do
      claims = %{
        "iss" => issuer_id,
        "iat" => now,
        "exp" => now + config.token_ttl_seconds,
        "aud" => "appstoreconnect-v1"
      }

      header = %{
        "alg" => "ES256",
        "kid" => key_id,
        "typ" => "JWT",
        "id" => key_id
      }

      try do
        compact = sign_locally(config, header, claims)
        {:ok, compact}
      rescue
        e in [ArgumentError, ErlangError, File.Error, MatchError] ->
          {:error, {:token_generation_failed, Exception.message(e)}}
      end
    end
  end

  @doc "Generate the App Store Connect API access token."
  @spec access_token(keyword()) :: {:ok, String.t()} | {:error, term()}
  def access_token(opts \\ []) do
    # App Store Connect uses the JWT directly as the token
    generate_jwt(opts)
  end

  @doc """
  Like `access_token/1` but also returns the unix-epoch expiry time, for cache use.
  """
  @spec access_token_with_expiry(keyword()) ::
          {:ok, String.t(), integer()} | {:error, term()}
  def access_token_with_expiry(opts \\ []) do
    config = Config.load(opts)

    with {:ok, token} <- generate_jwt(opts) do
      expires_at = System.system_time(:second) + config.token_ttl_seconds
      {:ok, token, expires_at}
    end
  end

  defp require_field(nil, name), do: {:error, {:missing_config, name}}
  defp require_field("", name), do: {:error, {:missing_config, name}}
  defp require_field(value, _), do: {:ok, value}

  defp sign_locally(config, header, claims) do
    jwk = Config.private_key_pem!(config) |> JOSE.JWK.from_pem()
    {_, compact} = JOSE.JWT.sign(jwk, header, claims) |> JOSE.JWS.compact()
    compact
  end
end
