defmodule AppleDeveloper.DistributionTest do
  use ExUnit.Case, async: true

  setup do
    bypass = Bypass.open()

    opts = [
      issuer_id: "test-issuer",
      key_id: "test-key",
      private_key: AppleDeveloper.TestKey.generate_private_key(),
      base_url: "http://localhost:#{bypass.port}",
      req_options: [retry: false]
    ]

    %{bypass: bypass, opts: opts}
  end

  test "filters live iOS versions without sending credentials as query parameters", %{
    bypass: bypass,
    opts: opts
  } do
    Bypass.expect_once(bypass, "GET", "/v1/apps/123/appStoreVersions", fn conn ->
      assert ["Bearer " <> _token] = Plug.Conn.get_req_header(conn, "authorization")

      assert URI.decode_query(conn.query_string) == %{
               "filter[platform]" => "IOS",
               "filter[appVersionState]" => "READY_FOR_DISTRIBUTION",
               "limit" => "1"
             }

      json(conn, 200, %{data: [%{id: "version-id", attributes: %{versionString: "2.3.0"}}]})
    end)

    query = [
      "filter[platform]": "IOS",
      "filter[appVersionState]": "READY_FOR_DISTRIBUTION",
      limit: 1
    ]

    assert {:ok,
            %{"data" => [%{"id" => "version-id", "attributes" => %{"versionString" => "2.3.0"}}]}} =
             AppleDeveloper.list_app_store_versions("123", opts ++ query)
  end

  test "fetches the build resource using a single encoded version ID", %{
    bypass: bypass,
    opts: opts
  } do
    Bypass.expect_once(bypass, fn conn ->
      assert conn.method == "GET"
      assert conn.request_path == "/v1/appStoreVersions/a%2Fb%20%2B%3F%23/build"
      assert URI.decode_query(conn.query_string) == %{"fields[builds]" => "version"}
      json(conn, 200, %{data: %{id: "build-id", attributes: %{version: "42"}}})
    end)

    assert {:ok, %{"data" => %{"attributes" => %{"version" => "42"}}}} =
             AppleDeveloper.get_app_store_version_build(
               "a/b +?#",
               opts ++ ["fields[builds]": "version"]
             )
  end

  test "forwards an opaque TestFlight cursor and preserves pagination links", %{
    bypass: bypass,
    opts: opts
  } do
    next = "https://api.appstoreconnect.apple.com/v1/betaGroups/testers/builds?cursor=next"

    Bypass.expect_once(bypass, "GET", "/v1/betaGroups/testers/builds", fn conn ->
      assert URI.decode_query(conn.query_string) == %{"cursor" => "a+b/c==", "limit" => "200"}
      json(conn, 200, %{data: [%{id: "beta-id"}], links: %{next: next}})
    end)

    assert {:ok, %{"data" => [%{"id" => "beta-id"}], "links" => %{"next" => ^next}}} =
             AppleDeveloper.list_beta_group_builds(
               "testers",
               opts ++ [cursor: "a+b/c==", limit: 200]
             )
  end

  test "returns Apple's error details when the API key cannot read a group", %{
    bypass: bypass,
    opts: opts
  } do
    Bypass.expect_once(bypass, "GET", "/v1/betaGroups/restricted/builds", fn conn ->
      json(conn, 403, %{errors: [%{code: "FORBIDDEN_ERROR"}]})
    end)

    assert {:error, %AppleDeveloper.Error{status: 403, details: details}} =
             AppleDeveloper.list_beta_group_builds("restricted", opts)

    assert %{"errors" => [%{"code" => "FORBIDDEN_ERROR"}]} = details
  end

  defp json(conn, status, body) do
    conn
    |> Plug.Conn.put_resp_content_type("application/json")
    |> Plug.Conn.resp(status, Jason.encode!(body))
  end
end
