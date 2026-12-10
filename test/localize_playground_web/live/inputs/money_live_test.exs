defmodule LocalizePlaygroundWeb.Inputs.MoneyLiveTest do
  use ExUnit.Case, async: true

  import Phoenix.ConnTest

  alias LocalizePlaygroundWeb.Inputs.MoneyLive

  @endpoint LocalizePlaygroundWeb.Endpoint

  defp render_money(params) do
    build_conn()
    |> get("/inputs/money", Map.put(params, "ui_locale", "en"))
    |> html_response(200)
  end

  defp submit(start_params, params) do
    socket = %Phoenix.LiveView.Socket{assigns: %{__changed__: %{}, live_action: :inputs_money}}
    {:ok, socket} = MoneyLive.mount(%{}, %{}, socket)
    {:noreply, socket} = MoneyLive.handle_params(start_params, "", socket)
    {:noreply, socket} = MoneyLive.handle_event("update", params, socket)
    {:live, :patch, %{to: to}} = socket.redirected
    URI.decode_query(URI.parse(to).query)
  end

  describe "GET /inputs/money" do
    test "renders the sub-navigation with the Money family current" do
      html = render_money(%{"locale" => "de"})

      assert html =~ ~s(aria-current="page" href="/inputs/money?locale=de")
      assert html =~ ~s(name="money_input[amount]")
    end

    test "defaults the currency to the locale's own" do
      assert render_money(%{"locale" => "de-CH"}) =~ ~s(data-currency="CHF")
      assert render_money(%{"locale" => "ja"}) =~ ~s(data-currency="JPY")
    end

    test "takes a known default currency, in any case" do
      assert render_money(%{"locale" => "de", "default_currency" => "gbp"}) =~
               ~s(data-currency="GBP")
    end

    test "ignores an unknown default currency" do
      for currency <- ["ZZZ", "", "usd; drop", ["EUR"], %{"a" => "b"}] do
        assert render_money(%{"locale" => "de", "default_currency" => currency}) =~
                 ~s(data-currency="EUR")
      end
    end

    test "casts the submitted amount in the locale" do
      html =
        render_money(%{
          "locale" => "de",
          "money_input" => %{"amount" => "1.234,5", "currency" => "EUR"}
        })

      assert html =~ "Money.new(:EUR, &quot;1234.5&quot;)"
    end

    test "reports an amount that does not cast" do
      html = render_money(%{"money_input" => %{"amount" => "abc", "currency" => "ZZZ"}})

      assert html =~ "lp-input-failed"
    end

    test "embeds the picker with the known preferred currencies only" do
      html = render_money(%{"picker" => "1", "preferred" => "eur, zzz, USD, EUR"})

      assert html =~ ~s(data-preferred="EUR,USD")
      assert html =~ "preferred_currencies={[:EUR, :USD]}"
    end

    test "reports an invalid locale and renders in en" do
      html = render_money(%{"locale" => "xx-invalid-!!"})

      assert html =~ "lp-error"
      assert html =~ "The field renders in en."
    end
  end

  describe "handle_event update" do
    test "keeps the currencies while the locale stays" do
      query =
        submit(%{"locale" => "de"}, %{
          "locale" => "de",
          "default_currency" => "CHF",
          "picker" => "1",
          "money_input" => %{"amount" => "12", "currency" => "USD"}
        })

      assert query["default_currency"] == "CHF"
      assert query["money_input[currency]"] == "USD"
      assert query["money_input[amount]"] == "12"
      assert query["picker"] == "1"
    end

    test "drops the currencies when the locale changes" do
      query =
        submit(%{"locale" => "de"}, %{
          "locale" => "ja",
          "default_currency" => "EUR",
          "money_input" => %{"amount" => "12", "currency" => "EUR"}
        })

      assert query["locale"] == "ja"
      refute Map.has_key?(query, "default_currency")
      refute Map.has_key?(query, "money_input[currency]")
      assert query["money_input[amount]"] == "12"
    end
  end

  describe "the formatter options" do
    test "set the component's options and show what the library makes of them" do
      html =
        render_money(%{
          "locale" => "de",
          "fo_allow_decimal_padding" => "true",
          "fo_on_invalid_paste" => "truncate"
        })

      assert html =~
               ~s(data-formatter-options="{&quot;allowDecimalPadding&quot;:true,&quot;onInvalidPaste&quot;:&quot;truncate&quot;}")

      assert html =~
               "formatter_options={[allow_decimal_padding: true, on_invalid_paste: :truncate]}"

      assert html =~ ~s(<option value="truncate" selected)
      assert html =~ "{:ok, %{"
    end

    test "show the option the library refuses and leave it out of the field" do
      html =
        render_money(%{"fo_decimal_character_alternative" => "x", "fo_select_on_focus" => "true"})

      assert html =~ "Money.Input.FormatterOptionsError"
      assert html =~ ~s(data-formatter-options="{&quot;selectOnFocus&quot;:true}")

      assert html =~
               ~s(id="fo_decimal_character_alternative" name="fo_decimal_character_alternative" type="text" value="x")
    end

    test "render no result and no attribute when none is set" do
      html = render_money(%{"fo_leading_zero" => "bogus", "fo_wheel_step" => ""})

      refute html =~ "FormatterOptions.validate/1"
      refute html =~ "formatter_options={"
      refute html =~ "data-formatter-options="
    end

    test "stay in the URL when the locale changes, without the blank ones" do
      query =
        submit(%{"locale" => "en"}, %{
          "locale" => "fr",
          "fo_select_on_focus" => "true",
          "fo_wheel_step" => "",
          "fo_up_down_step" => "a lot"
        })

      assert query["fo_select_on_focus"] == "true"
      assert query["fo_up_down_step"] == "a lot"
      refute Map.has_key?(query, "fo_wheel_step")
    end
  end
end
