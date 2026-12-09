defmodule LocalizePlaygroundWeb.UnitsLiveTest do
  use ExUnit.Case, async: true

  import Phoenix.ConnTest

  @endpoint LocalizePlaygroundWeb.Endpoint

  defp render_units(locale) do
    build_conn()
    |> get("/units", %{"locale" => locale, "ui_locale" => "en"})
    |> html_response(200)
  end

  describe "the measurement system for the locale" do
    test "comes from likely subtags for a bare language" do
      html = render_units("en")

      assert html =~ "measurement system \u2068<code>us</code>"
      assert html =~ "Localize.Unit.html#measurement_system_from_locale"
    end

    test "comes from the territory" do
      assert render_units("en-GB") =~ "measurement system \u2068<code>uk</code>"
      assert render_units("de") =~ "measurement system \u2068<code>metric</code>"
    end

    test "honours the -u-ms and -u-rg keywords" do
      assert render_units("en-u-ms-metric") =~ "measurement system \u2068<code>metric</code>"
      assert render_units("en-u-rg-gbzzzz") =~ "measurement system \u2068<code>uk</code>"
    end

    test "is not claimed for an invalid locale" do
      html = render_units("xx")

      refute html =~ "measurement system \u2068"
    end
  end
end
