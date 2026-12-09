defmodule LocalizePlaygroundWeb.InputsLive do
  @moduledoc """
  Inputs tab — exercises the `localize_number_inputs` components:
  `<.number_input>` and `<.percent_input>`.

  One locale drives both fields. Each field shows what the browser
  submits, the value `Localize.Inputs.Number.Parser` reads from it on
  the server, and what `Localize.Inputs.Number.Validator` says about
  that value against the bounds the field is rendered with.

  The featured locales show how the percent sign moves: after the
  figure in `en`, after a space in `de` and `fr`, before it in `tr`,
  and in the locale's own digits in `ar-EG` and `fa`.

  """

  use LocalizePlaygroundWeb, :live_view

  import Localize.Inputs.Number.Components, only: [number_input: 1, percent_input: 1]

  alias Localize.Inputs.Number.{Parser, Validator}
  alias LocalizePlaygroundWeb.NumberView

  @featured_locales ["en", "de", "tr", "fr", "ar-EG", "fa"]

  @default_locale "en"

  # The bounds each field is rendered and validated with. The percent
  # bounds are percent figures: `max: 100` is 100%.
  @number_bounds [min: 0, max: 1_000_000, decimals: 2]
  @percent_bounds [min: 0, max: 100, decimals: 1]

  @initial_number Decimal.new("1234.5")
  @initial_percent Decimal.new("0.45")

  @impl true
  def mount(params, _session, socket) do
    locale = locale_param(params)

    socket =
      socket
      |> assign(:current_locale, locale)
      |> assign(:locale_options, NumberView.locale_options())
      |> assign(:featured_locales, featured_samples())
      |> assign(:number_bounds, @number_bounds)
      |> assign(:percent_bounds, @percent_bounds)
      |> assign(:number_value, @initial_number)
      |> assign(:percent_value, @initial_percent)
      |> assign(:js, true)
      |> put_locale(locale)
      |> compute()

    {:ok, socket}
  end

  @impl true
  def handle_event("update", params, socket) do
    socket =
      socket
      |> put_submitted(params, "number", :number_value)
      |> put_submitted(params, "percent", :percent_value)
      |> assign(:js, params["js"] == "true")
      |> compute()
      |> change_locale(params["locale"])

    {:noreply, socket}
  end

  def handle_event("pick_locale", %{"locale" => locale}, socket) do
    if locale in @featured_locales do
      {:noreply, change_locale(socket, locale)}
    else
      {:noreply, socket}
    end
  end

  defp locale_param(%{"locale" => locale}) when is_binary(locale) and locale != "" do
    locale
  end

  defp locale_param(_params) do
    @default_locale
  end

  # The percent sample for each featured locale, formatted by Localize,
  # so the buttons show the difference before one is picked.
  defp featured_samples do
    Enum.map(@featured_locales, fn locale ->
      case Localize.Number.to_string(0.45, locale: locale, format: :percent) do
        {:ok, sample} -> {locale, sample}
        {:error, _exception} -> {locale, locale}
      end
    end)
  end

  defp put_submitted(socket, params, key, assign_key) do
    case Map.fetch(params, key) do
      {:ok, text} when is_binary(text) -> assign(socket, assign_key, text)
      _other -> socket
    end
  end

  # A changed locale carries the parsed values across, so the fields
  # show the same numbers in the new locale rather than reparsing the
  # old locale's text under the new one.
  defp change_locale(socket, locale) when is_binary(locale) do
    if locale == socket.assigns.locale do
      socket
    else
      socket
      |> assign(:number_value, carried_value(socket.assigns.number_result))
      |> assign(:percent_value, carried_value(socket.assigns.percent_result))
      |> put_locale(locale)
      |> compute()
    end
  end

  defp change_locale(socket, _locale) do
    socket
  end

  defp carried_value({:ok, %Decimal{} = value}) do
    value
  end

  defp carried_value(_result) do
    nil
  end

  # The locale is validated once, here; the components and the parser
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
        |> assign(:language_tag, fallback)
        |> assign(:locale_error, Exception.message(exception))
    end
  end

  defp compute(socket) do
    language_tag = socket.assigns.language_tag

    number_result = parse(socket.assigns.number_value, &Parser.parse_number/2, language_tag)
    percent_result = parse(socket.assigns.percent_value, &Parser.parse_percent/2, language_tag)

    socket
    |> assign(:number_result, number_result)
    |> assign(:percent_result, percent_result)
    |> assign(
      :number_validation,
      validate(number_result, &Validator.validate_number/2, @number_bounds)
    )
    |> assign(
      :percent_validation,
      validate(percent_result, &Validator.validate_percent/2, @percent_bounds)
    )
  end

  defp parse(%Decimal{} = value, _parser, _language_tag) do
    {:ok, value}
  end

  defp parse(nil, _parser, _language_tag) do
    {:ok, nil}
  end

  defp parse(text, parser, language_tag) when is_binary(text) do
    parser.(text, locale: language_tag)
  end

  defp validate({:ok, value}, validator, bounds) do
    validator.(value, bounds)
  end

  defp validate({:error, _exception}, _validator, _bounds) do
    :not_parsed
  end

  @impl true
  def render(assigns) do
    ~H"""
    <form phx-change="update" phx-submit="update" class="lp-form" autocomplete="off">
      <.section title={gettext("Locale")}>
        <div class="lp-dt-top">
          <.field label={gettext("Locale")} for="locale" hint={gettext("Drives both fields, the parser and the validator.")}>
            <input id="locale" name="locale" type="text" list="input-locales" value={@locale} phx-debounce="300" />
            <datalist id="input-locales">
              <option :for={l <- @locale_options} value={l}></option>
            </datalist>
          </.field>
        </div>

        <div class="lp-mf2-examples lp-input-locales">
          <button
            :for={{locale, sample} <- @featured_locales}
            type="button"
            class={["lp-mf2-example-btn", @locale == locale && "active"]}
            phx-click="pick_locale"
            phx-value-locale={locale}
          >
            <code>{locale}</code> <span dir="auto">{sample}</span>
          </button>
        </div>

        <label class="lp-checkbox-row">
          <input type="checkbox" name="js" value="true" checked={@js} />
          <span>
            {gettext("Format as the user types (the NumberInput hook with AutoNumeric). Turn it off to send any text to the server and see the parser and validator errors.")}
          </span>
        </label>

        <div :if={@locale_error} class="lp-error">
          <strong>{gettext("Error:")}</strong> {@locale_error} {gettext("The fields render in en.")}
        </div>
      </.section>

      <.section title={gettext("Number input")}>
        <p class="lp-muted lp-help-text">
          <code>&lt;.number_input name="number" locale=&#123;@locale&#125; min=&#123;0&#125; max=&#123;1_000_000&#125; decimals=&#123;2&#125; /&gt;</code>
        </p>

        <.field label={gettext("Number")} for={field_id("number", @js)}>
          <.number_input
            name="number"
            id={field_id("number", @js)}
            js={@js}
            value={@number_value}
            locale={@language_tag}
            min={@number_bounds[:min]}
            max={@number_bounds[:max]}
            decimals={@number_bounds[:decimals]}
            class="lp-number-input"
          />
        </.field>

        <.outcome
          submitted={@number_value}
          call={parse_call("parse_number", @number_value, @locale)}
          result={@number_result}
          validation={@number_validation}
        />
      </.section>

      <.section title={gettext("Percent input")}>
        <p class="lp-muted lp-help-text">
          <code>&lt;.percent_input name="percent" locale=&#123;@locale&#125; min=&#123;0&#125; max=&#123;100&#125; decimals=&#123;1&#125; /&gt;</code>
        </p>

        <p class="lp-muted lp-help-text">
          {gettext("The field holds the figure, 45 for 45%, and the parser returns the fraction, 0.45. The sign is placed from the locale's percent pattern. Pasting 45% puts 45 in the field.")}
        </p>

        <.field label={gettext("Percent")} for={field_id("percent", @js)}>
          <.percent_input
            name="percent"
            id={field_id("percent", @js)}
            js={@js}
            value={@percent_value}
            locale={@language_tag}
            min={@percent_bounds[:min]}
            max={@percent_bounds[:max]}
            decimals={@percent_bounds[:decimals]}
            class="lp-number-input"
          />
        </.field>

        <.outcome
          submitted={@percent_value}
          call={parse_call("parse_percent", @percent_value, @locale)}
          result={@percent_result}
          validation={@percent_validation}
        />
      </.section>
    </form>
    """
  end

  attr(:submitted, :any, required: true)
  attr(:call, :string, required: true)
  attr(:result, :any, required: true)
  attr(:validation, :any, required: true)

  defp outcome(assigns) do
    ~H"""
    <dl class="lp-meta-table">
      <dt>{gettext("Submitted")}</dt>
      <dd><code dir={submitted_direction(@submitted)}>{submitted_text(@submitted)}</code></dd>
      <dt>{gettext("Parsed")}</dt>
      <dd>
        <code class="lp-input-call">{@call}</code>
        <code class={["lp-input-parsed", parse_failed?(@result) && "lp-input-failed"]}>{parsed_text(@result)}</code>
      </dd>
      <dt>{gettext("Validation")}</dt>
      <dd>
        <ul :if={match?([_ | _], validation_errors(@validation))} class="lp-input-errors">
          <li :for={{kind, message} <- validation_errors(@validation)}><code>{inspect(kind)}</code> {message}</li>
        </ul>
        <code :if={not match?([_ | _], validation_errors(@validation))}>{validation_text(@validation)}</code>
      </dd>
    </dl>
    """
  end

  # A field changes id when the hook is switched on or off, so LiveView
  # mounts it afresh rather than patching a hook onto, or off, a live
  # element.
  defp field_id(name, true) do
    name
  end

  defp field_id(name, false) do
    name <> "-plain"
  end

  defp submitted_text(%Decimal{} = value) do
    gettext("nothing yet: the field was rendered from {$value}", value: inspect(value))
  end

  defp submitted_text(nil) do
    "nil"
  end

  defp submitted_text(text) when is_binary(text) do
    inspect(text)
  end

  # Before a submission the cell holds a translated sentence, which takes
  # its direction from its own text; after one it holds code, which is LTR.
  defp submitted_direction(%Decimal{}) do
    "auto"
  end

  defp submitted_direction(_submitted) do
    "ltr"
  end

  defp parse_call(function, %Decimal{}, _locale) do
    # The leading `#` keeps the line a comment in the code block it is shown in.
    "# " <>
      gettext("nothing to parse until the field submits text ({$function})",
        function: "Parser.#{function}/2"
      )
  end

  defp parse_call(function, value, locale) do
    "Localize.Inputs.Number.Parser.#{function}(#{inspect(value)}, locale: #{inspect(locale)})"
  end

  defp parsed_text({:ok, value}) do
    "{:ok, #{inspect(value)}}"
  end

  defp parsed_text({:error, exception}) do
    "{:error, #{inspect(exception.__struct__)}} — #{Exception.message(exception)}"
  end

  defp parse_failed?({:error, _exception}) do
    true
  end

  defp parse_failed?(_result) do
    false
  end

  defp validation_errors({:error, %Localize.Inputs.ValidationError{errors: errors}}) do
    errors
  end

  defp validation_errors(_validation) do
    []
  end

  defp validation_text(:ok) do
    ":ok"
  end

  defp validation_text(:not_parsed) do
    "— (not validated: the text did not parse)"
  end

  defp validation_text({:error, exception}) do
    Exception.message(exception)
  end
end
