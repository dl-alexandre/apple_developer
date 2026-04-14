#!/usr/bin/env elixir

# App Store Connect API Live Test
# Tests your Apple Developer credentials against real API

Mix.install([
  {:apple_developer, path: "."},
  {:dotenv, "~> 3.0"}
])

require Logger

Dotenv.load()

defmodule AppleDeveloperLiveTest do
  def run do
    IO.puts("=" <> String.duplicate("=", 70))
    IO.puts("APP STORE CONNECT API - LIVE TEST")
    IO.puts("=" <> String.duplicate("=", 70))
    IO.puts("")

    # Configure from environment
    Application.put_env(:apple_developer, :issuer_id, System.get_env("APPLE_DEVELOPER_ISSUER_ID"))
    Application.put_env(:apple_developer, :key_id, System.get_env("APPLE_DEVELOPER_KEY_ID"))

    Application.put_env(
      :apple_developer,
      :private_key_path,
      System.get_env("APPLE_DEVELOPER_PRIVATE_KEY_PATH")
    )

    {:ok, _} = Application.ensure_all_started(:apple_developer)
    IO.puts("✅ Apple Developer application started")
    IO.puts("")

    # Show config
    IO.puts("Configuration:")

    IO.puts(
      "  Issuer ID: #{String.slice(System.get_env("APPLE_DEVELOPER_ISSUER_ID") || "NOT SET", 0, 8)}..."
    )

    IO.puts("  Key ID: #{System.get_env("APPLE_DEVELOPER_KEY_ID") || "NOT SET"}")
    IO.puts("")

    # Test 1: Token generation
    IO.puts("► Test 1: JWT Token Generation")
    IO.puts(String.duplicate("-", 50))

    case AppleDeveloper.Token.generate_jwt([]) do
      {:ok, jwt} ->
        IO.puts("✅ Token generated successfully")
        IO.puts("   Length: #{String.length(jwt)} characters")
        IO.puts("   Preview: #{String.slice(jwt, 0, 50)}...")
        IO.puts("")

        # Test 2: List apps
        IO.puts("► Test 2: List Apps (App Store Connect)")
        IO.puts(String.duplicate("-", 50))

        case AppleDeveloper.list_apps(limit: 5) do
          {:ok, %{"data" => apps}} ->
            count = length(apps)
            IO.puts("✅ Successfully connected to App Store Connect!")
            IO.puts("   Found #{count} app(s)")

            Enum.take(apps, 3)
            |> Enum.each(fn app ->
              name = get_in(app, ["attributes", "name"]) || "Unknown"
              bundle_id = get_in(app, ["attributes", "bundleId"]) || "Unknown"
              IO.puts("   - #{name} (#{bundle_id})")
            end)

            if count > 3, do: IO.puts("   ... and #{count - 3} more")
            IO.puts("")
            IO.puts("🎉 All tests passed! Your credentials work!")

          {:error, %AppleDeveloper.Error{status: 401} = error} ->
            IO.puts("❌ Authentication failed (401)")
            IO.puts("   Message: #{error.message}")
            IO.puts("   💡 Check that your Issuer ID and Key ID are correct")
            IO.puts("   💡 Verify the .p8 key file hasn't been revoked in App Store Connect")

          {:error, %AppleDeveloper.Error{} = error} ->
            IO.puts("⚠️  API returned: #{error.status}")
            IO.puts("   Message: #{error.message}")

          {:error, reason} ->
            IO.puts("❌ API call failed")
            IO.puts("   Reason: #{inspect(reason)}")
        end

      {:error, {:missing_config, field}} ->
        IO.puts("❌ Missing configuration: #{field}")
        IO.puts("   Check your .env file has all required variables")

      {:error, reason} ->
        IO.puts("❌ Token generation failed")
        IO.puts("   Reason: #{inspect(reason)}")
    end

    IO.puts("")
    IO.puts("=" <> String.duplicate("=", 70))
    IO.puts("Test complete")
    IO.puts("=" <> String.duplicate("=", 70))
  end
end

AppleDeveloperLiveTest.run()
