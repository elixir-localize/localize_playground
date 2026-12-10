defmodule LocalizePlaygroundWeb.Inputs.NumberLiveTest do
  use ExUnit.Case, async: true

  import Phoenix.ConnTest

  alias LocalizePlaygroundWeb.Inputs.NumberLive

  @endpoint LocalizePlaygroundWeb.Endpoint

  defp render_number(params) do
    build_conn()
    |> get("/inputs/number", Map.put(params, "ui_locale", "en"))
    |> html_response(200)
  end

  defp mounted(params) do
    {:ok, socket} = NumberLive.mount(params, %{}, %Phoenix.LiveView.Socket{})
    socket
  end

  defp submit(socket, params) do
    {:noreply, socket} = NumberLive.handle_event("update", params, socket)
    socket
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

    test "renders the per mille input with the locale's sign" do
      html = render_number(%{"locale" => "de"})

      assert html =~ ~s(name="permille")
      assert html =~ "permille-input-wrapper"
      assert html =~ ~s(data-permille="‰")

      assert render_number(%{"locale" => "fa"}) =~ ~s(data-permille="؉")
    end
  end

  describe "per mille update events" do
    test "a typed figure is parsed as the fraction and validated in figures" do
      socket =
        mounted(%{"locale" => "de"})
        |> submit(%{"permille" => "12,5", "locale" => "de"})

      assert {:ok, %Decimal{} = fraction} = socket.assigns.permille_result
      assert Decimal.equal?(fraction, Decimal.new("0.0125"))
      assert socket.assigns.permille_validation == :ok
    end

    test "a figure above 1000 fails the bound" do
      socket =
        mounted(%{"locale" => "en"})
        |> submit(%{"permille" => "1200", "locale" => "en"})

      assert {:ok, _fraction} = socket.assigns.permille_result
      assert {:error, _exception} = socket.assigns.permille_validation
    end

    test "a changed locale carries the per mille value across" do
      socket =
        mounted(%{"locale" => "en"})
        |> submit(%{"permille" => "45", "locale" => "en"})
        |> submit(%{"locale" => "fa"})

      assert {:ok, %Decimal{} = fraction} = socket.assigns.permille_result
      assert Decimal.equal?(fraction, Decimal.new("0.045"))
    end
  end
end
