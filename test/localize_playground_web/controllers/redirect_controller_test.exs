defmodule LocalizePlaygroundWeb.RedirectControllerTest do
  use ExUnit.Case, async: true

  import Phoenix.ConnTest

  @endpoint LocalizePlaygroundWeb.Endpoint

  # Each page of the retired localize_inputs_playground and the page
  # that replaced it.
  @moved [
    {"/number", "/inputs/number"},
    {"/number/input", "/inputs/number"},
    {"/number/parse", "/inputs/number/parse"},
    {"/number/format", "/inputs/number/format"},
    {"/number/locale", "/inputs/number/locale"},
    {"/date", "/inputs/date"},
    {"/date/input", "/inputs/date"},
    {"/date/range", "/inputs/date/range"},
    {"/date/range-picker", "/inputs/date/range-picker"},
    {"/date/live", "/inputs/date/live"},
    {"/money", "/inputs/money"},
    {"/money/input", "/inputs/money"},
    {"/unit", "/inputs/unit"},
    {"/unit/input", "/inputs/unit"}
  ]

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

  describe "the retired localize_inputs_playground paths" do
    for {old, new} <- @moved do
      test "#{old} redirects to #{new}" do
        assert redirected_to(get(build_conn(), unquote(old)), 302) == unquote(new)
      end

      test "#{old} keeps the query string" do
        conn = get(build_conn(), unquote(old) <> "?locale=de&input=1.234%2C5")

        assert redirected_to(conn, 302) == unquote(new) <> "?locale=de&input=1.234%2C5"
      end
    end
  end
end
