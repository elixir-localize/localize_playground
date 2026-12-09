defmodule LocalizePlaygroundWeb.CalendarsLiveTest do
  use ExUnit.Case, async: true

  import Phoenix.ConnTest

  @endpoint LocalizePlaygroundWeb.Endpoint

  defp render_calendars(locale) do
    build_conn()
    |> get("/calendars", %{"locale" => locale, "ui_locale" => "en"})
    |> html_response(200)
  end

  # The week info list as its terms and values, in order.
  defp week_info(html) do
    case Regex.run(~r/Week info for the locale.*?<dl[^>]*>(.*?)<\/dl>/s, html) do
      [_, list] ->
        list
        |> String.split(~r/<[^>]+>/)
        |> Enum.map(&String.trim/1)
        |> Enum.reject(&(&1 == ""))

      nil ->
        nil
    end
  end

  describe "the week info for the locale" do
    test "takes the territory from likely subtags for a bare language" do
      assert [
               "Territory",
               "US",
               "First day of week",
               "Sun (7)",
               "Minimum days in first week",
               "1" | _
             ] =
               week_info(render_calendars("en"))
    end

    test "uses the territory's week data" do
      assert [
               "Territory",
               "SA",
               "First day of week",
               "Sun (7)",
               "Minimum days in first week",
               "1",
               "Weekend",
               "Fri (5), Sat (6)",
               "Weekdays",
               "Mon (1), Tue (2), Wed (3), Thu (4), Sun (7)"
             ] = week_info(render_calendars("ar-SA"))
    end

    test "honours the -u-fw and -u-rg keywords" do
      assert ["Territory", "US", "First day of week", "Mon (1)" | _] =
               week_info(render_calendars("en-u-fw-mon"))

      assert [
               "Territory",
               "GB",
               "First day of week",
               "Mon (1)",
               "Minimum days in first week",
               "4" | _
             ] =
               week_info(render_calendars("en-u-rg-gbzzzz"))
    end

    test "is hidden for an invalid locale" do
      assert is_nil(week_info(render_calendars("xx")))
    end
  end
end
