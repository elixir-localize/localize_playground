defmodule LocalizePlaygroundWeb.Router do
  use LocalizePlaygroundWeb, :router

  pipeline :browser do
    plug(:accepts, ["html"])
    plug(:fetch_session)
    plug(:fetch_live_flash)
    plug(:put_root_layout, html: {LocalizePlaygroundWeb.Layouts, :root})
    plug(:protect_from_forgery)
    plug(:put_secure_browser_headers)

    plug(Localize.Plug.PutLocale,
      from: [:query, :session, :accept_language],
      param: "ui_locale",
      gettext: LocalizePlaygroundWeb.Gettext
    )

    plug(Localize.Plug.PutSession, as: :string)
  end

  scope "/", LocalizePlaygroundWeb do
    pipe_through(:browser)

    post("/ui-locale", UiLocaleController, :update)

    get("/hexdocs/*path", HexDocsProxy, :show)

    live("/", LocalesLive, :locales)
    live("/locales", LocalesLive, :locales)
    live("/numbers", PageLive, :numbers)
    # The Inputs section has one page per input family.
    get("/inputs", RedirectController, :show, assigns: %{to: "/inputs/number"})
    live("/inputs/number", Inputs.NumberLive, :inputs_number)
    live("/inputs/number/parse", Inputs.TablesLive, :inputs_number_parse)
    live("/inputs/number/format", Inputs.TablesLive, :inputs_number_format)
    live("/inputs/number/locale", Inputs.TablesLive, :inputs_number_locale)
    live("/inputs/date", Inputs.DateLive, :inputs_date)
    live("/inputs/date/range", Inputs.DateLive, :inputs_date_range)
    live("/inputs/date/range-picker", Inputs.DateLive, :inputs_date_range_picker)
    live("/inputs/date/live", Inputs.DateLive, :inputs_date_live)
    live("/inputs/money", Inputs.MoneyLive, :inputs_money)
    live("/inputs/money/parse", Inputs.TablesLive, :inputs_money_parse)
    live("/inputs/money/format", Inputs.TablesLive, :inputs_money_format)
    live("/inputs/money/locale", Inputs.TablesLive, :inputs_money_locale)
    live("/inputs/unit", Inputs.UnitLive, :inputs_unit)
    get("/inputs/form", InputsFormController, :show)
    post("/inputs/form", InputsFormController, :create)

    # The pages of the retired localize_inputs_playground, so its links
    # keep working once inputs.elixir-localize.com points here. The
    # query string is carried over.
    get("/number", RedirectController, :show, assigns: %{to: "/inputs/number"})
    get("/number/input", RedirectController, :show, assigns: %{to: "/inputs/number"})
    get("/number/parse", RedirectController, :show, assigns: %{to: "/inputs/number/parse"})
    get("/number/format", RedirectController, :show, assigns: %{to: "/inputs/number/format"})
    get("/number/locale", RedirectController, :show, assigns: %{to: "/inputs/number/locale"})
    get("/date", RedirectController, :show, assigns: %{to: "/inputs/date"})
    get("/date/input", RedirectController, :show, assigns: %{to: "/inputs/date"})
    get("/date/range", RedirectController, :show, assigns: %{to: "/inputs/date/range"})

    get("/date/range-picker", RedirectController, :show,
      assigns: %{to: "/inputs/date/range-picker"}
    )

    get("/date/live", RedirectController, :show, assigns: %{to: "/inputs/date/live"})
    get("/money", RedirectController, :show, assigns: %{to: "/inputs/money"})
    get("/money/input", RedirectController, :show, assigns: %{to: "/inputs/money"})
    get("/unit", RedirectController, :show, assigns: %{to: "/inputs/unit"})
    get("/unit/input", RedirectController, :show, assigns: %{to: "/inputs/unit"})

    # The pages of the retired money_input_playground, so its links keep
    # working once elixir-money-input.fly.dev points here. Its "/" was
    # the input page; here "/" is the Locales page, so only these move.
    # Its parse table defaulted to number mode and its format table to
    # money mode, and `mode` picked the other.
    get("/input", RedirectController, :show, assigns: %{to: "/inputs/money"})

    get("/parse", RedirectController, :show,
      assigns: %{to: "/inputs/number/parse", modes: %{"money" => "/inputs/money/parse"}}
    )

    get("/format", RedirectController, :show,
      assigns: %{to: "/inputs/money/format", modes: %{"number" => "/inputs/number/format"}}
    )

    get("/locale", RedirectController, :show, assigns: %{to: "/inputs/money/locale"})

    live("/dates", DatesLive, :dates)
    live("/intervals", IntervalsLive, :intervals)
    live("/durations", DurationsLive, :durations)
    live("/units", UnitsLive, :units)
    live("/messages", MessagesLive, :messages)
    live("/lists", ListsLive, :lists)
    live("/calendars", CalendarsLive, :calendars)
    live("/collation", CollationLive, :collation)
  end
end
