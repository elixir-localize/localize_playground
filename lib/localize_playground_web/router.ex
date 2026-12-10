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
    live("/inputs/unit", Inputs.UnitLive, :inputs_unit)

    # The pages of the retired localize_inputs_playground, so its links
    # keep working once inputs.elixir-localize.com points here. The
    # query string is carried over.
    get("/number", RedirectController, :show, assigns: %{to: "/inputs/number"})
    get("/number/input", RedirectController, :show, assigns: %{to: "/inputs/number"})
    get("/number/parse", RedirectController, :show, assigns: %{to: "/inputs/number/parse"})
    get("/number/format", RedirectController, :show, assigns: %{to: "/inputs/number/format"})
    get("/number/locale", RedirectController, :show, assigns: %{to: "/inputs/number/locale"})
    get("/unit", RedirectController, :show, assigns: %{to: "/inputs/unit"})
    get("/unit/input", RedirectController, :show, assigns: %{to: "/inputs/unit"})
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
