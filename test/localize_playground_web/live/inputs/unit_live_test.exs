defmodule LocalizePlaygroundWeb.Inputs.UnitLiveTest do
  use ExUnit.Case, async: true

  import Phoenix.ConnTest

  alias LocalizePlaygroundWeb.Inputs.UnitLive

  @endpoint LocalizePlaygroundWeb.Endpoint

  defp render_unit(params) do
    build_conn()
    |> get("/inputs/unit", Map.put(params, "ui_locale", "en"))
    |> html_response(200)
  end

  defp mounted(params) do
    {:ok, socket} = UnitLive.mount(params, %{}, %Phoenix.LiveView.Socket{})
    socket
  end

  defp submit(socket, params) do
    {:noreply, socket} = UnitLive.handle_event("update", params, socket)
    socket
  end

  describe "GET /inputs/unit" do
    test "renders the sub-navigation with the Unit page current" do
      html = render_unit(%{"locale" => "de"})

      assert html =~ ~s(class="lp-subtabs")
      assert html =~ ~s(href="/inputs/number?locale=de")
      assert html =~ ~s(aria-current="page" href="/inputs/unit?locale=de")
    end

    test "the unit picker's labels are in the page's locale" do
      html = render_unit(%{"locale" => "de"})

      assert html =~ ~s(aria-label="Einheit auswählen")
      assert html =~ "Alle Einheiten"
      assert render_unit(%{"locale" => "en"}) =~ ~s(aria-label="Choose unit")
    end

    test "selects the locale's first preferred unit" do
      assert render_unit(%{"locale" => "de"}) =~
               "Localize.Unit.new(Decimal.new(&quot;1.75&quot;), &quot;millimeter&quot;)"

      assert render_unit(%{"locale" => "en"}) =~
               "Localize.Unit.new(Decimal.new(&quot;1.75&quot;), &quot;inch&quot;)"
    end

    test "takes a known category from the query" do
      assert render_unit(%{"locale" => "de", "category" => "mass"}) =~
               ~s(category="mass")
    end

    test "falls back to length for an unknown, blank or non-string category" do
      for category <- ["bogus", "", ["mass"], %{"x" => "y"}] do
        assert render_unit(%{"category" => category}) =~ ~s(category="length")
      end
    end

    test "reports an invalid locale and renders in en" do
      html = render_unit(%{"locale" => "xx-invalid-!!"})

      assert html =~ "lp-error"
      assert html =~ "The field renders in en."
    end
  end

  describe "update events" do
    test "a typed amount is parsed in the locale and validated with the unit" do
      socket =
        mounted(%{"locale" => "de"})
        |> submit(%{"unit" => %{"amount" => "2.500,5", "unit" => "meter"}})

      assert {:ok, %Decimal{} = amount} = socket.assigns.amount_result
      assert Decimal.equal?(amount, Decimal.new("2500.5"))
      assert {:ok, %Localize.Unit{name: "meter"}} = socket.assigns.unit_result
      assert socket.assigns.validation == :ok
    end

    test "an unparseable amount is not validated and builds no unit" do
      socket =
        mounted(%{"locale" => "en"})
        |> submit(%{"unit" => %{"amount" => "12abc", "unit" => "meter"}})

      assert {:error, _exception} = socket.assigns.amount_result
      assert socket.assigns.unit_result == nil
      assert socket.assigns.validation == :not_parsed
    end

    test "a forged unit is reported by the validator" do
      socket =
        mounted(%{"locale" => "en"})
        |> submit(%{"unit" => %{"amount" => "3", "unit" => "bogon"}})

      assert {:error, %Localize.Inputs.ValidationError{errors: errors}} =
               socket.assigns.validation

      assert Keyword.get(errors, :unit) =~ "bogon"
    end

    test "a unit from another category is reported by the validator" do
      socket =
        mounted(%{"locale" => "en"})
        |> submit(%{"unit" => %{"amount" => "3", "unit" => "kilogram"}})

      assert {:error, %Localize.Inputs.ValidationError{errors: errors}} =
               socket.assigns.validation

      assert Keyword.has_key?(errors, :unit)
    end

    test "a new category keeps the amount and selects its first preferred unit" do
      socket =
        mounted(%{"locale" => "de"})
        |> submit(%{"unit" => %{"amount" => "4", "unit" => "meter"}, "category" => "mass"})

      assert socket.assigns.category == "mass"
      assert socket.assigns.value == %{"amount" => "4", "unit" => "milligram"}
    end

    test "an unknown category is ignored" do
      socket =
        mounted(%{"locale" => "de"})
        |> submit(%{"category" => "bogus"})

      assert socket.assigns.category == "length"
    end

    test "a new locale carries the parsed amount and selects its preferred unit" do
      socket =
        mounted(%{"locale" => "de"})
        |> submit(%{"unit" => %{"amount" => "2.500,5", "unit" => "meter"}})
        |> submit(%{"locale" => "en"})

      assert %{"amount" => %Decimal{} = amount, "unit" => "inch"} = socket.assigns.value
      assert Decimal.equal?(amount, Decimal.new("2500.5"))
    end

    test "malformed submissions leave the value as it was" do
      socket = mounted(%{"locale" => "en"})

      for params <- [%{"unit" => "3 meters"}, %{"unit" => ["3"]}, %{}, %{"locale" => ["en"]}] do
        assert submit(socket, params).assigns.value == socket.assigns.value
      end
    end

    test "non-string amount and unit parts are treated as missing" do
      socket =
        mounted(%{"locale" => "en"})
        |> submit(%{"unit" => %{"amount" => ["1"], "unit" => %{"a" => "b"}}})

      assert socket.assigns.value == %{"amount" => nil, "unit" => "inch"}
    end
  end
end
