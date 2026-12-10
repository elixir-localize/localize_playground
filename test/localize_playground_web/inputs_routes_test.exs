defmodule LocalizePlaygroundWeb.InputsRoutesTest do
  @moduledoc """
  Every route of the Inputs section, and every old path that redirects
  into it, requested with hostile query parameters: unknown, empty,
  over-long and control-character locales, garbage categories, amounts
  and text, and parameters of the wrong shape. Each request must render
  or redirect; none may raise or answer with an error.

  Ported from `localize_inputs_playground`'s smoke test. The money and
  date routes join when their pages land.
  """

  use ExUnit.Case, async: true

  import Phoenix.ConnTest

  @endpoint LocalizePlaygroundWeb.Endpoint

  @pages ~w(/inputs/number /inputs/unit /inputs/number/parse /inputs/number/format /inputs/number/locale
             /inputs/date /inputs/date/range /inputs/date/range-picker /inputs/date/live /inputs/money
             /inputs/money/parse /inputs/money/format /inputs/money/locale /inputs/form)

  @redirects ~w(/inputs /number /number/input /number/parse /number/format /number/locale /unit /unit/input
                 /date /date/input /date/range /date/range-picker /date/live /money /money/input
                 /input /parse /format /locale)

  @bad_locales [
    "",
    "xx-XX",
    "garbage",
    "🙂",
    "en-u-ca-zzzz",
    "und",
    "root",
    "en\u0000",
    "\u202Een",
    "../../etc/passwd",
    ":\"\"",
    String.duplicate("a", 200),
    String.duplicate("en-", 500)
  ]

  @bad_text [
    "",
    "garbage",
    "1.2.3.4",
    "🙂",
    "1e999999999",
    "-1e-999999999",
    "NaN",
    "Infinity",
    "∞",
    "(45)",
    "--1",
    "%",
    "١٢٣٤٫٥",
    "\u202E1,234",
    "<script>alert(1)</script>",
    String.duplicate("9", 100),
    String.duplicate("1,", 5_000)
  ]

  # Values aimed at the formatter options: steps and paddings out of
  # range, characters the library refuses, and every choice in the
  # wrong case.
  @bad_formatter_values [
    "0",
    "-1",
    "1e50",
    "1e-50",
    "1e6200",
    "19",
    "99999999999999999999999",
    "progressive ",
    "TRUE",
    "none ",
    "-",
    "\u200B",
    "Start"
  ]

  @bad_categories [
    "",
    "bogus",
    "🙂",
    "Length",
    "length ",
    "year-duration-x",
    String.duplicate("z", 300)
  ]

  # Parameters of a shape no form sends: lists and maps where a
  # string is expected.
  @bad_shapes ["[]=1", "[a]=1", "[][]=1"]

  describe "every page" do
    test "renders with a hostile locale" do
      for page <- @pages, locale <- @bad_locales do
        assert_renders(page, [{"locale", locale}])
      end
    end

    test "renders with a hostile interface locale" do
      for page <- @pages, ui_locale <- @bad_locales do
        assert_renders(page, [{"ui_locale", ui_locale}])
      end
    end

    test "renders with a parameter of the wrong shape" do
      for page <- @pages,
          name <-
            ~w(locale ui_locale category input amount currency calendar date trip trip_from event default_currency picker preferred money_input fo_wheel_step fo_select_on_focus fo_allow_decimal_padding),
          shape <- @bad_shapes do
        conn = get(build_conn(), page <> "?ui_locale=en&" <> name <> shape)

        assert conn.status == 200, "#{page}?#{name}#{shape} answered #{conn.status}"
      end
    end
  end

  describe "the Money page" do
    test "renders with hostile formatter options" do
      names =
        for {option, _kind} <- LocalizePlaygroundWeb.FormatterOptionsView.controls(),
            do: "fo_#{option}"

      for value <- @bad_text ++ @bad_formatter_values do
        assert_renders("/inputs/money", Enum.map(names, &{&1, value}))
      end
    end
  end

  describe "the plain form" do
    test "parses hostile text in every field" do
      for text <- @bad_text, locale <- ["en", "ar", "xx-XX"] do
        params = %{
          "ui_locale" => "en",
          "locale" => locale,
          "number" => text,
          "date" => text,
          "money" => %{"amount" => text, "currency" => text},
          "unit" => %{"amount" => text, "unit" => text}
        }

        conn = post(build_conn(), "/inputs/form", params)

        assert conn.status == 200, "#{inspect(text)} in #{locale} answered #{conn.status}"
      end
    end

    test "parses fields of the wrong shape" do
      for value <- [["1"], %{"a" => "1"}, "1", [%{}], %{"amount" => ["1"], "unit" => %{}}] do
        params = %{
          "ui_locale" => "en",
          "locale" => value,
          "number" => value,
          "date" => value,
          "money" => value,
          "unit" => value
        }

        conn = post(build_conn(), "/inputs/form", params)

        assert conn.status == 200, "#{inspect(value)} answered #{conn.status}"
      end
    end
  end

  describe "the Unit page" do
    test "renders with a hostile locale and category" do
      for locale <- ["", "xx-XX", "🙂"], category <- @bad_categories do
        assert_renders("/inputs/unit", [{"locale", locale}, {"category", category}])
      end
    end
  end

  describe "the tables" do
    test "render with hostile text to parse" do
      for input <- @bad_text do
        assert_renders("/inputs/number/parse", [{"input", input}])
      end
    end

    test "render with a hostile amount to format" do
      for amount <- @bad_text do
        assert_renders("/inputs/number/format", [{"amount", amount}])
      end
    end

    test "render the money tables with hostile text, amount and currency" do
      for text <- @bad_text do
        assert_renders("/inputs/money/parse", [{"input", text}, {"currency", text}])
        assert_renders("/inputs/money/format", [{"amount", text}, {"currency", text}])
        assert_renders("/inputs/money/locale", [{"currency", text}, {"locale", text}])
      end
    end
  end

  describe "every old path" do
    test "redirects with hostile parameters" do
      for path <- @redirects, locale <- @bad_locales do
        conn = get(build_conn(), path <> "?" <> URI.encode_query([{"locale", locale}]))

        assert conn.status == 302
        assert [location] = Plug.Conn.get_resp_header(conn, "location")
        assert String.starts_with?(location, "/inputs/")
      end
    end
  end

  defp assert_renders(path, params) do
    conn = get(build_conn(), path, Map.new([{"ui_locale", "en"} | params]))

    if conn.status != 200 do
      flunk("#{path} with #{inspect(params)} answered #{conn.status}")
    end
  end
end
