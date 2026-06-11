defmodule AppleDeveloper.ClientTest do
  @moduledoc """
  Tests for AppleDeveloper.Client module using Bypass for HTTP mocking.
  """

  use ExUnit.Case, async: false

  alias AppleDeveloper.Client

  setup do
    bypass = Bypass.open()
    private_key = AppleDeveloper.TestKey.generate_private_key()

    # Configure the application env for the test
    original_env = Application.get_all_env(:apple_developer)

    Application.put_all_env(
      apple_developer: [
        issuer_id: "TEST-ISSUER-123",
        key_id: "TEST-KEY-456",
        private_key: private_key,
        base_url: "http://localhost:#{bypass.port}",
        req_options: [retry: false]
      ]
    )

    # Clear the TokenCache before each test
    AppleDeveloper.TokenCache.clear()

    on_exit(fn ->
      # Restore original env
      Application.put_all_env(apple_developer: original_env)
    end)

    {:ok, %{bypass: bypass}}
  end

  describe "get/2" do
    test "successfully makes authenticated request", %{bypass: bypass} do
      Bypass.expect(bypass, fn conn ->
        assert conn.method == "GET"
        assert conn.request_path == "/v1/apps"

        # Check authorization header exists
        headers = Enum.map(conn.req_headers, fn {k, _} -> k end)
        assert "authorization" in headers

        Plug.Conn.resp(conn, 200, Jason.encode!(%{"data" => []}))
      end)

      assert {:ok, body} = Client.get("/v1/apps", [])
      assert Jason.decode!(body) == %{"data" => []}
    end

    test "handles 4xx errors", %{bypass: bypass} do
      Bypass.expect(bypass, fn conn ->
        Plug.Conn.resp(
          conn,
          404,
          Jason.encode!(%{
            "errors" => [
              %{
                "id" => "123",
                "status" => "404",
                "code" => "NOT_FOUND",
                "title" => "Not Found",
                "detail" => "Resource not found"
              }
            ]
          })
        )
      end)

      assert {:error, %AppleDeveloper.Error{status: 404}} =
               Client.get("/v1/apps/invalid-id", [])
    end

    test "handles 5xx errors", %{bypass: bypass} do
      Bypass.expect(bypass, fn conn ->
        Plug.Conn.resp(
          conn,
          500,
          Jason.encode!(%{
            "errors" => [
              %{
                "id" => "error-1",
                "status" => "500",
                "code" => "INTERNAL_ERROR",
                "title" => "Internal Error",
                "detail" => "Internal server error"
              }
            ]
          })
        )
      end)

      assert {:error, %AppleDeveloper.Error{status: 500}} =
               Client.get("/v1/apps", [])
    end

    test "handles network errors", %{bypass: bypass} do
      Bypass.down(bypass)

      assert {:error, {:transport_error, _}} =
               Client.get("/v1/apps", [])
    end
  end

  describe "post/3" do
    test "successfully makes authenticated POST request", %{bypass: bypass} do
      Bypass.expect(bypass, fn conn ->
        assert conn.method == "POST"
        {:ok, body, conn} = Plug.Conn.read_body(conn)
        assert Jason.decode!(body) == %{"data" => %{"attributes" => %{}}}

        headers = Enum.map(conn.req_headers, fn {k, _} -> k end)
        assert "authorization" in headers
        assert "content-type" in headers

        Plug.Conn.resp(
          conn,
          201,
          Jason.encode!(%{
            "data" => %{
              "id" => "123",
              "type" => "apps"
            }
          })
        )
      end)

      assert {:ok, body} =
               Client.post("/v1/apps", %{"data" => %{"attributes" => %{}}}, [])

      assert Jason.decode!(body) == %{"data" => %{"id" => "123", "type" => "apps"}}
    end
  end

  describe "patch/3" do
    test "successfully makes authenticated PATCH request", %{bypass: bypass} do
      Bypass.expect(bypass, fn conn ->
        assert conn.method == "PATCH"
        {:ok, body, conn} = Plug.Conn.read_body(conn)
        assert Jason.decode!(body) == %{"data" => %{"id" => "123"}}

        Plug.Conn.resp(
          conn,
          200,
          Jason.encode!(%{
            "data" => %{
              "id" => "123",
              "type" => "apps"
            }
          })
        )
      end)

      assert {:ok, body} =
               Client.patch("/v1/apps/123", %{"data" => %{"id" => "123"}}, [])

      assert Jason.decode!(body) == %{"data" => %{"id" => "123", "type" => "apps"}}
    end
  end

  describe "delete/2" do
    test "successfully makes authenticated DELETE request", %{bypass: bypass} do
      Bypass.expect(bypass, fn conn ->
        assert conn.method == "DELETE"
        assert conn.request_path == "/v1/apps/123"

        Plug.Conn.resp(conn, 204, "")
      end)

      assert {:ok, _} = Client.delete("/v1/apps/123", [])
    end
  end
end
