defmodule AppleDeveloper.TokenCacheTest do
  @moduledoc """
  Tests for AppleDeveloper.TokenCache GenServer.
  """

  use ExUnit.Case, async: false

  alias AppleDeveloper.TokenCache

  setup do
    # Configure the application env for the test
    private_key = AppleDeveloper.TestKey.generate_private_key()

    original_env = Application.get_all_env(:apple_developer)

    Application.put_all_env(
      apple_developer: [
        issuer_id: "TEST-ISSUER-123",
        key_id: "TEST-KEY-456",
        private_key: private_key
      ]
    )

    # Clear cache before each test
    TokenCache.clear()

    on_exit(fn ->
      # Restore original env
      Application.put_all_env(apple_developer: original_env)
    end)

    :ok
  end

  describe "fetch/0" do
    test "generates new token on first call" do
      assert {:ok, token1} = TokenCache.fetch()
      assert is_binary(token1)

      # Verify it's a valid JWT (has 3 parts)
      assert String.split(token1, ".") |> length() == 3
    end

    test "returns cached token on subsequent calls" do
      assert {:ok, token1} = TokenCache.fetch()
      assert {:ok, token2} = TokenCache.fetch()

      assert token1 == token2
    end
  end

  describe "clear/0" do
    test "clears cache so next fetch generates new token" do
      assert {:ok, token1} = TokenCache.fetch()
      :ok = TokenCache.clear()
      assert {:ok, token2} = TokenCache.fetch()

      # Tokens should be different (different timestamps)
      assert token1 != token2
    end
  end
end
