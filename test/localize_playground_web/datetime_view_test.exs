defmodule LocalizePlaygroundWeb.DateTimeViewTest do
  use ExUnit.Case, async: true

  alias LocalizePlaygroundWeb.DateTimeView

  describe "calendar_options/0" do
    test "every option is a calendar module with a CLDR calendar type" do
      for {calendar, _label} <- DateTimeView.calendar_options() do
        assert Code.ensure_loaded?(calendar)
        assert is_atom(DateTimeView.cldr_calendar_type(calendar))
      end
    end
  end

  describe "calendar_from_param/1" do
    test "resolves the inspected form of an offered module" do
      assert {:ok, Calendrical.Hebrew} = DateTimeView.calendar_from_param("Calendrical.Hebrew")
      assert {:ok, Calendar.ISO} = DateTimeView.calendar_from_param("Calendar.ISO")
    end

    test "refuses CLDR calendar types and anything not offered" do
      assert :error = DateTimeView.calendar_from_param("hebrew")
      assert :error = DateTimeView.calendar_from_param("gregorian")
      assert :error = DateTimeView.calendar_from_param("Elixir.Calendrical.Hebrew")
      assert :error = DateTimeView.calendar_from_param("")
      assert :error = DateTimeView.calendar_from_param(nil)
    end
  end

  describe "cldr_calendar_type/1" do
    test "derives the CLDR type from the module" do
      assert :gregorian = DateTimeView.cldr_calendar_type(Calendar.ISO)
      assert :hebrew = DateTimeView.cldr_calendar_type(Calendrical.Hebrew)
      assert :dangi = DateTimeView.cldr_calendar_type(Calendrical.Korean)
    end
  end

  describe "convert_calendar/2" do
    test "converts dates and date-times into the calendar module" do
      assert {:ok, %Date{calendar: Calendrical.Hebrew}} =
               DateTimeView.convert_calendar(~D[2026-12-09], Calendrical.Hebrew)

      assert {:ok, %NaiveDateTime{calendar: Calendrical.Japanese}} =
               DateTimeView.convert_calendar(~N[2026-12-09 10:00:00], Calendrical.Japanese)

      assert {:ok, %DateTime{calendar: Calendrical.Persian}} =
               DateTimeView.convert_calendar(~U[2026-12-09 10:00:00Z], Calendrical.Persian)
    end

    test "returns a time unchanged" do
      assert {:ok, ~T[10:00:00]} = DateTimeView.convert_calendar(~T[10:00:00], Calendrical.Hebrew)
    end

    test "formats in the converted calendar" do
      {:ok, date} = DateTimeView.convert_calendar(~D[2026-12-09], Calendrical.Hebrew)

      assert {:ok, "29 Kislev 5787"} =
               DateTimeView.format_date(date, locale: "en", format: :medium)
    end
  end
end
