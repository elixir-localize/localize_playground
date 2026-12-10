defmodule LocalizePlaygroundWeb.RedirectControllerTest do
  use ExUnit.Case, async: true

  import Phoenix.ConnTest

  @endpoint LocalizePlaygroundWeb.Endpoint

  describe "GET /inputs" do
    test "redirects to the Number page" do
      conn = get(build_conn(), "/inputs")

      assert redirected_to(conn, 302) == "/inputs/number"
    end

    test "keeps the query string" do
      conn = get(build_conn(), "/inputs?locale=ar-EG&js=false")

      assert redirected_to(conn, 302) == "/inputs/number?locale=ar-EG&js=false"
    end
  end
end
