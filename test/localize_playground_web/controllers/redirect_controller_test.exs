defmodule LocalizePlaygroundWeb.RedirectControllerTest do
  use ExUnit.Case, async: true

  import Phoenix.ConnTest

  @endpoint LocalizePlaygroundWeb.Endpoint

  # Each page of the retired localize_inputs_playground and
  # money_input_playground, and the page that replaced it.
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
    {"/unit/input", "/inputs/unit"},
    {"/input", "/inputs/money"},
    {"/parse", "/inputs/number/parse"},
    {"/format", "/inputs/money/format"},
    {"/locale", "/inputs/money/locale"}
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

  describe "the retired playgrounds' paths" do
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

  describe "the retired money_input_playground tables" do
    test "follow the mode the old table was in" do
      assert redirected_to(get(build_conn(), "/parse?mode=money&input=%E2%82%AC5"), 302) ==
               "/inputs/money/parse?mode=money&input=%E2%82%AC5"

      assert redirected_to(get(build_conn(), "/parse?mode=number"), 302) ==
               "/inputs/number/parse?mode=number"

      assert redirected_to(get(build_conn(), "/format?mode=number&amount=5"), 302) ==
               "/inputs/number/format?mode=number&amount=5"

      assert redirected_to(get(build_conn(), "/format?mode=money"), 302) ==
               "/inputs/money/format?mode=money"
    end

    test "take the default target for an unknown or forged mode" do
      for query <- ["mode=", "mode=bogus", "mode[]=money", "mode[a]=number"] do
        assert redirected_to(get(build_conn(), "/parse?" <> query), 302) ==
                 "/inputs/number/parse?" <> query

        assert redirected_to(get(build_conn(), "/format?" <> query), 302) ==
                 "/inputs/money/format?" <> query
      end
    end
  end
end
