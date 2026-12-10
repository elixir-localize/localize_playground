defmodule LocalizePlaygroundWeb.Inputs.TablesLiveTest do
  use ExUnit.Case, async: true

  import Phoenix.ConnTest

  alias LocalizePlaygroundWeb.Inputs.TablesLive

  @endpoint LocalizePlaygroundWeb.Endpoint

  defp render_table(table, params) do
    render_table("number", table, params)
  end

  defp render_table(family, table, params) do
    build_conn()
    |> get("/inputs/#{family}/#{table}", Map.put(params, "ui_locale", "en"))
    |> html_response(200)
  end

  # The cells of the row for one locale, as text.
  defp row(html, locale) do
    [_whole, cells] =
      Regex.run(~r{<tr>\s*<td><code>#{Regex.escape(locale)}</code>(.*?)</tr>}s, html)

    cells
    |> String.replace(~r/<[^>]+>/, " ")
    |> String.replace(~r/\s+/, " ")
    |> String.trim()
  end

  describe "the sub-navigation" do
    test "marks the table's page within the Number family" do
      html = render_table("parse", %{"locale" => "de"})

      assert html =~ ~s(aria-current="page" href="/inputs/number?locale=de")
      assert html =~ ~s(aria-current="page" href="/inputs/number/parse?locale=de")
      assert html =~ ~s(href="/inputs/number/format?locale=de")
      assert html =~ ~s(href="/inputs/number/locale?locale=de")
    end
  end

  describe "GET /inputs/number/parse" do
    test "reads the same text differently in each locale" do
      html = render_table("parse", %{"input" => "1.234,56"})

      assert row(html, "de") =~ "1234.56 1234.56 1.234,56"
      assert row(html, "en") =~ "1.234,56"
      assert html =~ "lp-input-failed"
    end

    test "parses with the default text when none is given" do
      for params <- [%{}, %{"input" => ""}, %{"input" => ["1"]}, %{"input" => %{"a" => "b"}}] do
        assert row(render_table("parse", params), "en") =~ "1234.56 1234.56 1,234.56"
      end
    end

    test "survives text no locale can parse" do
      for input <- [
            "abc",
            "1e999999999",
            "--1",
            "١٢٣٤",
            "\u202E1,234",
            String.duplicate("9", 5_000)
          ] do
        assert render_table("parse", %{"input" => input}) =~ "lp-input-table"
      end
    end

    test "cuts over-long text before parsing" do
      html = render_table("parse", %{"input" => String.duplicate("1", 300)})

      assert html =~ ~s(value="#{String.duplicate("1", 200)}")
      refute html =~ String.duplicate("1", 201)
    end
  end

  describe "GET /inputs/number/format" do
    test "formats a canonical amount in each locale" do
      html = render_table("format", %{"amount" => "-9876543.21"})

      assert row(html, "de") =~ "-9.876.543,21"
      assert row(html, "en-IN") =~ "-98,76,543.21"
      refute html =~ "not in canonical form"
    end

    test "formats nothing for an amount not in canonical form" do
      for amount <- ["1,234.5", "1e999999999", "NaN", "Infinity", "1.", ".5", "12abc"] do
        html = render_table("format", %{"amount" => amount})

        assert html =~ "not in canonical form"
        assert row(html, "de") == "German —"
      end
    end
  end

  describe "GET /inputs/number/locale" do
    test "shows each separator with its code points" do
      html = render_table("locale", %{})

      assert row(html, "fr") =~ "U+002C"
      assert row(html, "fr") =~ "U+202F"
      assert row(html, "de-CH") =~ "U+0027"
    end

    test "shows the locale's number system" do
      assert row(render_table("locale", %{}), "fa") =~ "arabext"
    end
  end

  describe "the money tables" do
    test "mark their page within the Money family" do
      html = render_table("money", "format", %{"locale" => "de"})

      assert html =~ ~s(aria-current="page" href="/inputs/money?locale=de")
      assert html =~ ~s(aria-current="page" href="/inputs/money/format?locale=de")
      assert html =~ ~s(href="/inputs/money/parse?locale=de")
    end

    test "parse the text as money in each locale with the given currency" do
      html = render_table("money", "parse", %{"input" => "1.234,56", "currency" => "EUR"})

      assert row(html, "de") =~ "EUR 1234.56 1234.56"
      assert row(html, "en") =~ "Unable to create money from :EUR"
    end

    test "take the currency from a symbol in the text" do
      assert row(
               render_table("money", "parse", %{"input" => "$12.50", "currency" => "EUR"}),
               "en"
             ) =~
               "USD 12.5"
    end

    test "format a canonical amount in each locale to the currency's digits" do
      html = render_table("money", "format", %{"amount" => "1234.5", "currency" => "JPY"})

      # Half to even: 1234.5 yen is 1234.
      assert row(html, "en") =~ "¥1,234"
      assert row(html, "de") =~ "1.234\u00A0¥"
    end

    test "show the currency's symbol, position and digits for each locale" do
      html = render_table("money", "locale", %{"currency" => "CHF"})

      assert row(html, "de-CH") =~ "CHF"
      assert row(html, "en") =~ "prefix"
      assert row(html, "de") =~ "suffix"
    end

    test "default the currency to the locale's own, then to USD" do
      assert render_table("money", "locale", %{"locale" => "ja"}) =~
               ~s(<option value="JPY" selected)

      assert render_table("money", "locale", %{}) =~ ~s(<option value="USD" selected)

      assert render_table("money", "locale", %{"currency" => "nope"}) =~
               ~s(<option value="USD" selected)
    end
  end

  describe "update events" do
    defp socket(live_action) do
      socket = %Phoenix.LiveView.Socket{assigns: %{__changed__: %{}, live_action: live_action}}
      {:ok, socket} = TablesLive.mount(%{}, %{}, socket)
      {:noreply, socket} = TablesLive.handle_params(%{"locale" => "fr"}, "", socket)
      socket
    end

    defp patched_to(socket, params) do
      {:noreply, socket} = TablesLive.handle_event("update", params, socket)
      {:live, :patch, %{to: to}} = socket.redirected
      to
    end

    test "keep the text and the locale in the URL" do
      assert patched_to(socket(:inputs_number_parse), %{"input" => "1 234,5"}) ==
               "/inputs/number/parse?locale=fr&input=1+234%2C5"
    end

    test "keep the money table's currency in the URL" do
      assert patched_to(socket(:inputs_money_format), %{"amount" => "5", "currency" => "GBP"}) ==
               "/inputs/money/format?locale=fr&amount=5&currency=GBP"
    end

    test "drop parameters that are not strings or not the table's" do
      assert patched_to(socket(:inputs_number_format), %{"amount" => ["1"], "other" => "x"}) ==
               "/inputs/number/format?locale=fr"
    end
  end
end
