defmodule LocalizePlaygroundWeb.Inputs.DateLive do
  @moduledoc """
  Date pages of the Inputs section — exercise the
  `localize_datetime_inputs` components.

  * `/inputs/date` shows `<.date_input>`, a text field with a popup
    grid driven by the `DatePicker` hook.

  * `/inputs/date/range` shows `<.date_range_input>`, two paired
    fields with a popup each.

  * `/inputs/date/range-picker` shows `<.date_range_picker>`, one
    popup in which the second click ends the range.

  * `/inputs/date/live` shows `DatePickerLive`, the LiveComponent that
    draws its grid on the server in the calendar's own months.

  A locale and a calendar module drive each page. Each field shows
  what the browser submits, beside the ISO 8601 carrier the component
  submits with it, what `Localize.Inputs.Date.Parser` or
  `Calendrical.Date.parse_range/2` reads from the text, and what
  `Localize.Inputs.Date.Validator` says about the result.

  The page state lives in the URL under the parameter names the
  components submit (`date`, `trip_from` and `trip_to`, `trip[from]`
  and `trip[to]`, `event`), the names the retired
  `localize_inputs_playground` pages used, so their links keep their
  values when they redirect here.

  """

  use LocalizePlaygroundWeb, :live_view

  import Localize.Inputs.Date.Components,
    only: [date_input: 1, date_range_input: 1, date_range_picker: 1]

  import LocalizePlaygroundWeb.InputsComponents,
    only: [inputs_nav: 1, parse_result: 1, validation_result: 1]

  alias Localize.Inputs.Date.Components.DatePickerLive
  alias Localize.Inputs.Date.{Parser, Validator}
  alias LocalizePlaygroundWeb.{DateTimeView, NumberView}

  @default_locale "en"

  @max_text_length 200

  # Each live action's page, the path it patches to, and the fields its
  # form submits: the flat names of `<.date_input>` and
  # `<.date_range_input>`, or the name of the map `<.date_range_picker>`
  # submits with the keys inside it.
  @pages %{
    inputs_date: {:input, "/inputs/date", {:flat, ~w(date date_iso)}},
    inputs_date_range:
      {:range, "/inputs/date/range", {:flat, ~w(trip_from trip_from_iso trip_to trip_to_iso)}},
    inputs_date_range_picker:
      {:range_picker, "/inputs/date/range-picker", {:nested, "trip", ~w(from from_iso to to_iso)}},
    inputs_date_live: {:live, "/inputs/date/live", {:flat, ~w(event event_iso)}}
  }

  @impl true
  def mount(_params, _session, socket) do
    {page, path, fields} = Map.fetch!(@pages, socket.assigns.live_action)

    socket =
      socket
      |> assign(:page, page)
      |> assign(:path, path)
      |> assign(:fields, fields)
      |> assign(:locale_options, NumberView.locale_options())
      |> assign(:calendar_options, DateTimeView.calendar_options())

    {:ok, socket}
  end

  @impl true
  def handle_params(params, _uri, socket) do
    socket =
      socket
      |> put_locale(text_param(params, "locale") || @default_locale)
      |> assign(:calendar, calendar_param(params))
      |> assign(:values, field_values(params, socket.assigns.fields))
      |> compute()

    {:noreply, socket}
  end

  @impl true
  def handle_event("update", params, socket) do
    query =
      params
      |> field_values(socket.assigns.fields)
      |> query_values(socket.assigns.fields)
      |> Map.put("locale", text_param(params, "locale") || socket.assigns.locale)
      |> Map.put("calendar", inspect(calendar_param(params)))

    {:noreply,
     push_patch(socket, to: socket.assigns.path <> "?" <> Plug.Conn.Query.encode(query))}
  end

  # Only a non-empty string is a value; a list or a map, which a forged
  # query can make of any parameter, is ignored. Text is cut to a
  # length no date needs.
  defp text_param(params, key) do
    case Map.fetch(params, key) do
      {:ok, text} when is_binary(text) and text != "" -> String.slice(text, 0, @max_text_length)
      _absent_or_not_text -> nil
    end
  end

  defp calendar_param(params) do
    text = text_param(params, "calendar")

    if is_nil(text) do
      Calendar.ISO
    else
      known_calendar(text)
    end
  end

  # A calendar is matched against the modules the page offers, so no
  # atom is made from the parameter.
  defp known_calendar(text) do
    case DateTimeView.calendar_from_param(text) do
      {:ok, calendar} -> calendar
      :error -> Calendar.ISO
    end
  end

  defp field_values(params, {:flat, keys}) do
    Map.new(keys, fn key -> {key, text_param(params, key)} end)
  end

  defp field_values(params, {:nested, name, keys}) do
    nested =
      case Map.fetch(params, name) do
        {:ok, %{} = map} -> map
        _absent_or_not_a_map -> %{}
      end

    Map.new(keys, fn key -> {key, text_param(nested, key)} end)
  end

  defp query_values(values, {:flat, _keys}) do
    reject_empty(values)
  end

  defp query_values(values, {:nested, name, _keys}) do
    nested = reject_empty(values)

    if map_size(nested) == 0 do
      %{}
    else
      %{name => nested}
    end
  end

  defp reject_empty(values) do
    values
    |> Enum.reject(fn {_key, value} -> is_nil(value) end)
    |> Map.new()
  end

  # The locale is validated once, here; the components and the parsers
  # are handed the resulting language tag.
  defp put_locale(socket, locale) do
    case Localize.validate_locale(locale) do
      {:ok, language_tag} ->
        socket
        |> assign(:locale, locale)
        |> assign(:current_locale, locale)
        |> assign(:language_tag, language_tag)
        |> assign(:locale_error, nil)

      {:error, exception} ->
        {:ok, fallback} = Localize.validate_locale(@default_locale)

        socket
        |> assign(:locale, locale)
        |> assign(:current_locale, @default_locale)
        |> assign(:language_tag, fallback)
        |> assign(:locale_error, Exception.message(exception))
    end
  end

  defp compute(%{assigns: %{page: page}} = socket) when page in [:input, :live] do
    {text_key, iso_key} = single_keys(page)
    values = socket.assigns.values
    options = [locale: socket.assigns.language_tag, calendar: socket.assigns.calendar]

    text_result = Parser.parse_date(values[text_key], options)
    iso_result = iso_date(values[iso_key])

    assign(socket, :outcome, %{
      text: values[text_key],
      iso: values[iso_key],
      text_result: text_result,
      iso_result: iso_result,
      validation: validate(chosen_date(iso_result, text_result), &Validator.validate_date/1)
    })
  end

  defp compute(%{assigns: %{page: page}} = socket) when page in [:range, :range_picker] do
    {from, to} = range_texts(page, socket.assigns.values)
    options = [locale: socket.assigns.language_tag, calendar: socket.assigns.calendar]

    range_result = parse_range(from, to, options)

    assign(socket, :outcome, %{
      from: from,
      to: to,
      range_result: range_result,
      validation: validate(range_result, &Validator.validate_date_range/1)
    })
  end

  defp single_keys(:input) do
    {"date", "date_iso"}
  end

  defp single_keys(:live) do
    {"event", "event_iso"}
  end

  defp range_texts(:range, values) do
    {values["trip_from"], values["trip_to"]}
  end

  defp range_texts(:range_picker, values) do
    {values["from"], values["to"]}
  end

  defp parse_range(nil, nil, _options) do
    {:ok, nil}
  end

  defp parse_range(from, to, options) do
    Calendrical.Date.parse_range({from || "", to || ""}, options)
  end

  defp iso_date(nil) do
    nil
  end

  defp iso_date(text) do
    case Date.from_iso8601(text) do
      {:ok, date} -> {:ok, date}
      {:error, reason} -> {:error, ArgumentError.exception("not an ISO 8601 date (#{reason})")}
    end
  end

  # The ISO carrier is lossless, so a server prefers it; the visible
  # text is read only when the carrier is absent.
  defp chosen_date({:ok, date}, _text_result) do
    {:ok, date}
  end

  defp chosen_date(_iso_result, text_result) do
    text_result
  end

  defp validate({:ok, nil}, _validator) do
    :ok
  end

  defp validate({:ok, value}, validator) do
    validator.(value)
  end

  defp validate({:error, _exception}, _validator) do
    :not_parsed
  end

  @impl true
  def render(assigns) do
    ~H"""
    <.inputs_nav current={:date} page={@page} locale={@locale} />

    <form phx-change="update" phx-submit="update" class="lp-form" autocomplete="off">
      <.section title={page_title(@page)}>
        <p class="lp-muted lp-help-text">{page_description(@page)}</p>

        <div class="lp-dt-top">
          <.field label={~t"Locale"} for="locale">
            <input id="locale" name="locale" type="text" list="input-locales" value={@locale} phx-debounce="300" />
            <datalist id="input-locales">
              <option :for={l <- @locale_options} value={l}></option>
            </datalist>
          </.field>

          <.field label={~t"Calendar"} for="calendar">
            <select id="calendar" name="calendar">
              <option
                :for={{calendar, label} <- @calendar_options}
                value={inspect(calendar)}
                selected={@calendar == calendar}
              >
                {label}
              </option>
            </select>
          </.field>
        </div>

        <div :if={@locale_error} class="lp-error">
          <strong>{~t"Error:"}</strong> {@locale_error} {~t"The fields render in en."}
        </div>
      </.section>

      <.section title={~t"Component"}>
        <pre class="lp-export"><code>{component_code(@page, @locale, @calendar)}</code></pre>

        <.date_field page={@page} values={@values} language_tag={@language_tag} calendar={@calendar} />

        <div :if={@page == :live} class="lp-input-actions">
          <button type="submit" class="lp-secondary-btn">{~t"Read the selection"}</button>
        </div>
      </.section>

      <.section title={~t"What the server reads"}>
        <.outcome page={@page} outcome={@outcome} locale={@locale} calendar={@calendar} />
      </.section>
    </form>
    """
  end

  attr(:page, :atom, required: true)
  attr(:values, :map, required: true)
  attr(:language_tag, :any, required: true)
  attr(:calendar, :atom, required: true)

  defp date_field(%{page: :input} = assigns) do
    ~H"""
    <.field label={~t"Date"} for="date">
      <.date_input
        name="date"
        id="date"
        value={@values["date_iso"] || @values["date"]}
        locale={@language_tag}
        calendar={@calendar}
      />
    </.field>
    """
  end

  defp date_field(%{page: :range} = assigns) do
    ~H"""
    <.field label={~t"Range"} for="trip_from">
      <.date_range_input
        name="trip"
        id="trip"
        value={%{"from" => @values["trip_from_iso"] || @values["trip_from"], "to" => @values["trip_to_iso"] || @values["trip_to"]}}
        locale={@language_tag}
        calendar={@calendar}
      />
    </.field>
    """
  end

  defp date_field(%{page: :range_picker} = assigns) do
    ~H"""
    <.field label={~t"Range"} for="trip">
      <.date_range_picker
        name="trip"
        id="trip"
        value={%{"from" => @values["from_iso"] || @values["from"], "to" => @values["to_iso"] || @values["to"]}}
        locale={@language_tag}
        calendar={@calendar}
      />
    </.field>
    """
  end

  defp date_field(%{page: :live} = assigns) do
    ~H"""
    <.field label={~t"Date"} for="event-date-text">
      <.live_component
        module={DatePickerLive}
        id="event-date"
        name="event"
        value={@values["event_iso"]}
        locale={@language_tag}
        calendar={@calendar}
      />
    </.field>
    """
  end

  attr(:page, :atom, required: true)
  attr(:outcome, :map, required: true)
  attr(:locale, :string, required: true)
  attr(:calendar, :atom, required: true)

  defp outcome(%{page: page} = assigns) when page in [:input, :live] do
    ~H"""
    <dl class="lp-meta-table">
      <dt>{~t"Submitted text"}</dt>
      <dd><code>{inspect(@outcome.text)}</code></dd>
      <dt>{~t"ISO carrier"}</dt>
      <dd>
        <code>{inspect(@outcome.iso)}</code>
        <.parse_result :if={@outcome.iso} result={@outcome.iso_result} />
      </dd>
      <dt>{~t"Parsed"}</dt>
      <dd>
        <code class="lp-input-call">{parse_date_call(@outcome.text, @locale, @calendar)}</code>
        <.parse_result result={@outcome.text_result} />
      </dd>
      <dt>{~t"Validation"}</dt>
      <dd><.validation_result validation={@outcome.validation} /></dd>
    </dl>
    """
  end

  defp outcome(assigns) do
    ~H"""
    <dl class="lp-meta-table">
      <dt>{~t"Submitted text"}</dt>
      <dd><code>{inspect({@outcome.from, @outcome.to})}</code></dd>
      <dt>{~t"Parsed"}</dt>
      <dd>
        <code class="lp-input-call">{parse_range_call(@outcome.from, @outcome.to, @locale, @calendar)}</code>
        <.parse_result result={@outcome.range_result} />
      </dd>
      <dt>{~t"Validation"}</dt>
      <dd><.validation_result validation={@outcome.validation} /></dd>
    </dl>
    """
  end

  defp page_title(:input) do
    ~t"Date input"
  end

  defp page_title(:range) do
    ~t"Date range input"
  end

  defp page_title(:range_picker) do
    ~t"Date range picker"
  end

  defp page_title(:live) do
    ~t"Server-rendered date grid"
  end

  defp page_description(:input) do
    ~t"A text field in the locale's date format with a popup grid. The grid follows the Gregorian months and takes its labels from the browser's Intl.DateTimeFormat in the chosen calendar. The field submits the text and an ISO 8601 carrier."
  end

  defp page_description(:range) do
    ~t"Two date fields, each with its own popup, submitted as the name suffixed _from and _to with an ISO 8601 carrier for each."
  end

  defp page_description(:range_picker) do
    ~t"One popup for the whole range: the first click sets the start, the second the end, and a third starts again."
  end

  defp page_description(:live) do
    ~t"A LiveComponent that draws its grid on the server in the calendar's own months, so Hebrew leap months, Islamic month ends and Persian Esfand come out right. Pick a day, then read the selection."
  end

  defp component_code(:input, locale, calendar) do
    """
    <.date_input
      name="date"
      locale="#{locale}"#{calendar_attr(calendar)}
    />\
    """
  end

  defp component_code(:range, locale, calendar) do
    """
    <.date_range_input
      name="trip"
      locale="#{locale}"#{calendar_attr(calendar)}
    />\
    """
  end

  defp component_code(:range_picker, locale, calendar) do
    """
    <.date_range_picker
      name="trip"
      locale="#{locale}"#{calendar_attr(calendar)}
    />\
    """
  end

  defp component_code(:live, locale, calendar) do
    """
    <.live_component
      module={Localize.Inputs.Date.Components.DatePickerLive}
      id="event-date"
      name="event"
      locale="#{locale}"#{calendar_attr(calendar)}
    />\
    """
  end

  defp calendar_attr(Calendar.ISO) do
    ""
  end

  defp calendar_attr(calendar) do
    "\n  calendar={#{inspect(calendar)}}"
  end

  defp parse_date_call(text, locale, calendar) do
    "Localize.Inputs.Date.Parser.parse_date(#{inspect(text)}, locale: #{inspect(locale)}, calendar: #{inspect(calendar)})"
  end

  defp parse_range_call(from, to, locale, calendar) do
    "Calendrical.Date.parse_range(#{inspect({from || "", to || ""})}, locale: #{inspect(locale)}, calendar: #{inspect(calendar)})"
  end
end
