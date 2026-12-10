defmodule LocalizePlaygroundWeb.Inputs.NumberLiveTest do
  use ExUnit.Case, async: true

  import Phoenix.ConnTest

  @endpoint LocalizePlaygroundWeb.Endpoint

  defp render_number(params) do
    build_conn()
    |> get("/inputs/number", Map.put(params, "ui_locale", "en"))
    |> html_response(200)
  end

  describe "GET /inputs/number" do
    test "renders the sub-navigation with the Number page current" do
      html = render_number(%{"locale" => "fr"})

      assert html =~ ~s(aria-current="page" href="/inputs/number?locale=fr")
      assert html =~ ~s(href="/inputs/unit?locale=fr")
    end

    test "lights the Inputs tab" do
      assert render_number(%{}) =~ ~s(<a class="active" href="/inputs/number">)
    end

    test "renders the number and percent inputs" do
      html = render_number(%{"locale" => "de"})

      assert html =~ ~s(name="number")
      assert html =~ ~s(name="percent")
    end
  end
end
