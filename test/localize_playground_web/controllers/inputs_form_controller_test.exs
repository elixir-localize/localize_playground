defmodule LocalizePlaygroundWeb.InputsFormControllerTest do
  use ExUnit.Case, async: true

  import Phoenix.ConnTest

  @endpoint LocalizePlaygroundWeb.Endpoint

  defp post_form(params) do
    build_conn()
    |> post("/inputs/form", Map.put(params, "ui_locale", "en"))
    |> html_response(200)
  end

  # The parse result shown for one field.
  defp result(html, field) do
    [_whole, text] = Regex.run(~r{<dt><code>#{field}</code></dt>\s*<dd>(.*?)</dd>}s, html)

    text
    |> String.replace(~r/<[^>]+>/, " ")
    |> String.replace(~r/\s+/, " ")
    |> String.trim()
  end

  describe "GET /inputs/form" do
    test "renders one input of each family in a form posted to the server" do
      html =
        html_response(
          get(build_conn(), "/inputs/form", %{"locale" => "de", "ui_locale" => "en"}),
          200
        )

      assert html =~ ~s(action="/inputs/form")
      assert html =~ ~s(name="_csrf_token")
      assert html =~ ~s(name="number")
      assert html =~ ~s(name="date")
      assert html =~ ~s(name="money[amount]")
      assert html =~ ~s(name="money[currency]" id="money_currency" value="EUR")
      assert html =~ ~s(name="unit[amount]")
      assert html =~ "Submit the form to see what the server parses."
    end

    test "lights the Inputs tab and the Plain form page" do
      html =
        html_response(
          get(build_conn(), "/inputs/form", %{"locale" => "de", "ui_locale" => "en"}),
          200
        )

      assert html =~ ~r{class="active"\s+href="/inputs/number\?locale=de"}
      assert html =~ ~s(aria-current="page" href="/inputs/form?locale=de")
    end

    test "renders every field without its hook" do
      html = html_response(get(build_conn(), "/inputs/form", %{"ui_locale" => "en"}), 200)

      refute html =~ ~s(phx-hook="NumberInput")
      refute html =~ ~s(phx-hook="DatePicker")
      refute html =~ ~s(phx-hook="MoneyInput")
      refute html =~ ~s(phx-hook="UnitPicker")
    end

    test "offers the units in a native select, labelled in the field's locale" do
      html =
        html_response(
          get(build_conn(), "/inputs/form", %{"locale" => "de", "ui_locale" => "en"}),
          200
        )

      assert html =~ ~r{<select[^>]*name="unit\[unit\]"}
      assert html =~ ~s(<option value="kilometer")
      assert html =~ ~s(label="Bevorzugt")
    end
  end

  describe "POST /inputs/form" do
    test "parses each field with the locale it was rendered in" do
      html =
        post_form(%{
          "locale" => "de",
          "number" => "1.234,5",
          "date" => "24.12.2026",
          "money" => %{"amount" => "12,50", "currency" => "EUR"},
          "unit" => %{"amount" => "1,8", "unit" => "meter"}
        })

      assert result(html, "number") =~ ~s|{:ok, Decimal.new(&quot;1234.5&quot;)}|
      assert result(html, "date") =~ "{:ok, ~D[2026-12-24]}"
      assert result(html, "money") =~ ~s|{:ok, Money.new(:EUR, &quot;12.50&quot;)}|
      assert result(html, "unit") =~ ~s|name: &quot;meter&quot;|
      assert result(html, "unit") =~ ~s|value: Decimal.new(&quot;1.8&quot;)|
    end

    test "submits the unit chosen in the select" do
      html = post_form(%{"locale" => "de", "unit" => %{"amount" => "2,5", "unit" => "kilometer"}})

      assert result(html, "unit") =~ ~s|name: &quot;kilometer&quot;|
      assert html =~ ~r{<option value="kilometer"[^>]*selected}
    end

    test "keeps what was typed in the fields" do
      html =
        post_form(%{"locale" => "de", "number" => "1.234,5", "money" => %{"amount" => "12,50"}})

      assert html =~ ~s(value="1.234,5")
      assert html =~ ~s(value="12,50")
    end

    test "reports text that does not parse and fields left empty" do
      html =
        post_form(%{
          "locale" => "en",
          "number" => "abc",
          "date" => "",
          "money" => %{"amount" => ""}
        })

      assert result(html, "number") =~ "{:error,"
      assert result(html, "date") =~ "Nothing was submitted."
      assert result(html, "money") =~ "Nothing was submitted."
    end

    test "reports an invalid locale and renders and parses in en" do
      html = post_form(%{"locale" => "xx-XX", "number" => "1,234.5"})

      assert html =~ "The fields render in en."
      assert result(html, "number") =~ ~s|{:ok, Decimal.new(&quot;1234.5&quot;)}|
    end
  end
end
