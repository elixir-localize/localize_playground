defmodule LocalizePlaygroundWeb.Inputs.DateLiveTest do
  use ExUnit.Case, async: true

  import Phoenix.ConnTest

  alias LocalizePlaygroundWeb.Inputs.DateLive

  @endpoint LocalizePlaygroundWeb.Endpoint

  defp render_date(path, params) do
    build_conn()
    |> get(path, Map.put(params, "ui_locale", "en"))
    |> html_response(200)
  end

  defp submit(live_action, params) do
    socket = %Phoenix.LiveView.Socket{assigns: %{__changed__: %{}, live_action: live_action}}
    {:ok, socket} = DateLive.mount(%{}, %{}, socket)
    {:noreply, socket} = DateLive.handle_params(%{}, "", socket)
    {:noreply, socket} = DateLive.handle_event("update", params, socket)
    socket
  end

  defp patched_to(socket) do
    {:live, :patch, %{to: to}} = socket.redirected
    to
  end

  describe "GET /inputs/date" do
    test "the picker's labels are in the page's locale, not the UI locale" do
      assert render_date("/inputs/date", %{"locale" => "de"}) =~ ~s(aria-label="Kalender öffnen")

      assert render_date("/inputs/date/range-picker", %{"locale" => "ja"}) =~
               ~s(aria-label="日付範囲を選択")

      assert render_date("/inputs/date/live", %{"locale" => "fr"}) =~
               ~s(aria-label="Ouvrir le calendrier")
    end

    test "renders the sub-navigation with the Date family and Input page current" do
      html = render_date("/inputs/date", %{"locale" => "de"})

      assert html =~ ~s(aria-current="page" href="/inputs/date?locale=de")
      assert html =~ ~s(href="/inputs/date/range?locale=de")
      assert html =~ ~s(href="/inputs/money?locale=de")
    end

    test "parses the submitted text in the chosen locale and calendar" do
      html =
        render_date("/inputs/date", %{
          "locale" => "de",
          "calendar" => "Calendrical.Hebrew",
          "date" => "10.05.5786 AM"
        })

      assert html =~ "~D[5786-05-10 Calendrical.Hebrew]"
    end

    test "reads a Hebrew common year's numeric months from Adar on" do
      for {text, date} <- [
            {"10.06.5786 AM", "~D[5786-06-10 Calendrical.Hebrew]"},
            {"10.07.5786 AM", "~D[5786-07-10 Calendrical.Hebrew]"},
            {"10.12.5786 AM", "~D[5786-12-10 Calendrical.Hebrew]"}
          ] do
        html =
          render_date("/inputs/date", %{
            "locale" => "de",
            "calendar" => "Calendrical.Hebrew",
            "date" => text
          })

        assert html =~ date
      end
    end

    test "reads the ISO carrier" do
      html = render_date("/inputs/date", %{"date" => "May 17, 2026", "date_iso" => "2026-05-17"})

      assert html =~ "{:ok, ~D[2026-05-17]}"
    end

    test "reports an ISO carrier that is not a date" do
      html = render_date("/inputs/date", %{"date_iso" => "2026-13-45"})

      assert html =~ "lp-input-failed"
    end

    test "falls back to the Gregorian calendar for an unknown calendar" do
      for calendar <- ["Elixir.Bogus", ":gregorian", "hebrew", "", "Calendrical.Nope"] do
        html = render_date("/inputs/date", %{"calendar" => calendar})

        assert html =~ ~s(<option value="Calendar.ISO" selected),
               "#{inspect(calendar)} did not fall back"
      end
    end

    test "reports an invalid locale and renders in en" do
      html = render_date("/inputs/date", %{"locale" => "xx-invalid-!!"})

      assert html =~ "lp-error"
      assert html =~ "The fields render in en."
    end
  end

  describe "the range pages" do
    test "parse a range from the flat field names" do
      html =
        render_date("/inputs/date/range", %{
          "trip_from_iso" => "2026-05-01",
          "trip_to_iso" => "2026-05-10"
        })

      assert html =~ ~s(name="trip_from")
      assert html =~ "lp-meta-table"
    end

    test "parse a range from the nested field names" do
      html =
        render_date("/inputs/date/range-picker", %{
          "trip" => %{"from_iso" => "2026-05-01", "to_iso" => "2026-05-10"}
        })

      assert html =~ ~s(name="trip[from]")
    end

    test "ignore a nested parameter that is not a map" do
      html = render_date("/inputs/date/range-picker", %{"trip" => "2026-05-01"})

      assert html =~ ~s(name="trip[from]")
    end
  end

  describe "the server-rendered grid page" do
    test "renders the DatePickerLive component" do
      html = render_date("/inputs/date/live", %{"event_iso" => "2026-05-17"})

      assert html =~ ~s(name="event_iso")
      assert html =~ "Read the selection"
    end
  end

  describe "handle_event update" do
    test "patches to the page's path with the field values, locale and calendar" do
      to =
        submit(:inputs_date, %{
          "locale" => "fr",
          "calendar" => "Calendrical.Persian",
          "date" => "17/05/2026",
          "date_iso" => "2026-05-17"
        })
        |> patched_to()

      assert to =~ "/inputs/date?"
      query = URI.decode_query(URI.parse(to).query)

      assert query["locale"] == "fr"
      assert query["calendar"] == "Calendrical.Persian"
      assert query["date_iso"] == "2026-05-17"
    end

    test "keeps the nested range names" do
      to =
        submit(:inputs_date_range_picker, %{"trip" => %{"from_iso" => "2026-05-01"}})
        |> patched_to()

      assert to =~ "/inputs/date/range-picker?"
      assert to =~ "trip[from_iso]=2026-05-01"
    end
  end
end
