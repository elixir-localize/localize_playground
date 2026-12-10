defmodule LocalizePlaygroundWeb.Inputs.UnitLive do
  @moduledoc """
  Unit page of the Inputs section — exercises
  `<.unit_input>` from `localize_number_inputs`.

  The field pairs a locale-formatted amount with a searchable unit
  picker for one category. The picker lists the units of the
  locale's measurement system first, then every unit of the
  category. The page shows what the browser submits, the amount
  `Localize.Inputs.Number.Parser` reads, the `Localize.Unit` the
  pair builds, what `Localize.Inputs.Number.Validator.validate_unit/2`
  says about it, and the data `Localize.Inputs.Number.Unit.unit_for_locale/2`
  gives the picker.

  """

  use LocalizePlaygroundWeb, :live_view

  import Localize.Inputs.Number.Components, only: [unit_input: 1]

  import LocalizePlaygroundWeb.InputsComponents,
    only: [inputs_nav: 1, parse_result: 1, validation_result: 1]

  alias Localize.Inputs.Number.{Parser, Unit, Validator}
  alias LocalizePlaygroundWeb.NumberView

  @default_locale "en"
  @default_category "length"

  @initial_value %{"amount" => Decimal.new("1.75"), "unit" => nil}

  @impl true
  def mount(params, _session, socket) do
    socket =
      socket
      |> assign(:locale_options, NumberView.locale_options())
      |> assign(:categories, Enum.sort(Unit.known_categories()))
      |> assign(:category, category_param(params))
      |> assign(:value, @initial_value)
      |> put_locale(locale_param(params))
      |> compute()

    {:ok, socket}
  end

  @impl true
  def handle_event("update", params, socket) do
    socket =
      socket
      |> put_submitted(params)
      |> change_category(params["category"])
      |> change_locale(params["locale"])
      |> compute()

    {:noreply, socket}
  end

  defp locale_param(%{"locale" => locale}) when is_binary(locale) and locale != "" do
    locale
  end

  defp locale_param(_params) do
    @default_locale
  end

  defp category_param(%{"category" => category}) do
    known_category(category, @default_category)
  end

  defp category_param(_params) do
    @default_category
  end

  # A category is accepted only if it is one the picker offers;
  # anything else keeps the fallback.
  defp known_category(category, fallback) do
    if category in Unit.known_categories() do
      category
    else
      fallback
    end
  end

  defp put_submitted(socket, %{"unit" => %{} = submitted}) do
    value = %{
      "amount" => text_or_nil(submitted["amount"]),
      "unit" => text_or_nil(submitted["unit"])
    }

    assign(socket, :value, value)
  end

  defp put_submitted(socket, _params) do
    socket
  end

  defp text_or_nil(text) when is_binary(text) do
    text
  end

  defp text_or_nil(_other) do
    nil
  end

  # A new category clears the unit, so the picker selects the first
  # preferred unit of the new category for the locale.
  defp change_category(socket, category) when is_binary(category) do
    category = known_category(category, socket.assigns.category)

    if category == socket.assigns.category do
      socket
    else
      socket
      |> assign(:category, category)
      |> update(:value, &Map.put(&1, "unit", nil))
    end
  end

  defp change_category(socket, _category) do
    socket
  end

  # A changed locale carries the parsed amount across, so the field
  # shows the same number in the new locale rather than reparsing the
  # old locale's text under the new one. The unit is cleared, so the
  # picker selects the new locale's preferred unit.
  defp change_locale(socket, locale) when is_binary(locale) and locale != "" do
    if locale == socket.assigns.locale do
      socket
    else
      amount = carried_amount(socket.assigns.amount_result)

      socket
      |> assign(:value, %{"amount" => amount, "unit" => nil})
      |> put_locale(locale)
    end
  end

  defp change_locale(socket, _locale) do
    socket
  end

  defp carried_amount({:ok, %Decimal{} = amount}) do
    amount
  end

  defp carried_amount(_result) do
    nil
  end

  # The locale is validated once, here; the component, the parser and
  # the unit data are handed the resulting language tag.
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

  defp compute(socket) do
    %{language_tag: language_tag, category: category, value: value} = socket.assigns
    unit_data = Unit.unit_for_locale(language_tag, category: category)
    value = Map.update!(value, "unit", &(&1 || first_preferred_unit(unit_data)))
    amount_result = parse_amount(value["amount"], language_tag)

    socket
    |> assign(:value, value)
    |> assign(:unit_data, unit_data)
    |> assign(:amount_result, amount_result)
    |> assign(:unit_result, build_unit(amount_result, value["unit"]))
    |> assign(:validation, validate(amount_result, value["unit"], category))
  end

  # With no unit given, `<.unit_input>` selects the locale's first
  # preferred unit; the page uses the same one.
  defp first_preferred_unit({:ok, %Unit{preferred_units: [{name, _display_name} | _]}}) do
    name
  end

  defp first_preferred_unit(_unit_data) do
    nil
  end

  defp parse_amount(%Decimal{} = amount, _language_tag) do
    {:ok, amount}
  end

  defp parse_amount(nil, _language_tag) do
    {:ok, nil}
  end

  defp parse_amount(text, language_tag) when is_binary(text) do
    Parser.parse_number(text, locale: language_tag)
  end

  defp build_unit({:ok, %Decimal{} = amount}, unit) when is_binary(unit) do
    Localize.Unit.new(amount, unit)
  end

  defp build_unit(_amount_result, _unit) do
    nil
  end

  defp validate({:ok, amount}, unit, category) do
    Validator.validate_unit(%{"amount" => amount, "unit" => unit}, category: category)
  end

  defp validate({:error, _exception}, _unit, _category) do
    :not_parsed
  end

  @impl true
  def render(assigns) do
    ~H"""
    <.inputs_nav current={:unit} locale={@current_locale} />

    <form phx-change="update" phx-submit="update" class="lp-form" autocomplete="off">
      <.section title={~t"Locale and category"}>
        <div class="lp-dt-top">
          <.field label={~t"Locale"} for="locale" hint={~t"Drives the field, the picker, the parser and the unit data."}>
            <input id="locale" name="locale" type="text" list="unit-locales" value={@locale} phx-debounce="300" />
            <datalist id="unit-locales">
              <option :for={l <- @locale_options} value={l}></option>
            </datalist>
          </.field>

          <.field label={~t"Category"} for="category">
            <select id="category" name="category">
              <option :for={category <- @categories} value={category} selected={category == @category}>{category}</option>
            </select>
          </.field>
        </div>

        <div :if={@locale_error} class="lp-error">
          <strong>{~t"Error:"}</strong> {@locale_error} {~t"The field renders in en."}
        </div>
      </.section>

      <.section title={~t"Unit input"}>
        <p class="lp-muted lp-help-text">
          <code>{component_call(@category, @language_tag)}</code>
        </p>

        <.field label={~t"Amount and unit"} for="unit-amount">
          <.unit_input
            name="unit"
            id="unit"
            category={@category}
            value={@value}
            locale={@language_tag}
            class="lp-unit-input"
            input_class="lp-number-input"
          />
        </.field>

        <dl class="lp-meta-table">
          <dt>{~t"Submitted"}</dt>
          <dd><code>{inspect(@value)}</code></dd>
          <dt>{~t"Parsed"}</dt>
          <dd>
            <code class="lp-input-call">{parse_call(@value["amount"], @locale)}</code>
            <.parse_result result={@amount_result} />
          </dd>
          <dt>{~t"Unit"}</dt>
          <dd>
            <code class="lp-input-call">{unit_call(@amount_result, @value["unit"])}</code>
            <.parse_result :if={@unit_result} result={@unit_result} />
          </dd>
          <dt>{~t"Validation"}</dt>
          <dd><.validation_result validation={@validation} /></dd>
        </dl>
      </.section>

      <.section title={~t"Unit data"}>
        <p class="lp-muted lp-help-text">
          {raw(~t"What #{function = "<code>Localize.Inputs.Number.Unit.unit_for_locale/2</code>"} returns for the locale and category: the measurement system, the preferred units and every unit of the category, named in the locale.")}
        </p>
        <pre class="lp-export">{unit_data_text(@unit_data)}</pre>
      </.section>
    </form>
    """
  end

  defp component_call(category, language_tag) do
    locale = Localize.LanguageTag.to_string(language_tag)
    ~s(<.unit_input name="unit" category="#{category}" locale="#{locale}" />)
  end

  defp parse_call(%Decimal{}, _locale) do
    # The leading `#` keeps the line a comment in the code block it is shown in.
    call = "Parser.parse_number/2"
    "# " <> ~t"nothing to parse until the field submits text (#{function = call})"
  end

  defp parse_call(amount, locale) do
    "Localize.Inputs.Number.Parser.parse_number(#{inspect(amount)}, locale: #{inspect(locale)})"
  end

  defp unit_call({:ok, %Decimal{} = amount}, unit) when is_binary(unit) do
    "Localize.Unit.new(#{inspect(amount)}, #{inspect(unit)})"
  end

  defp unit_call(_amount_result, _unit) do
    "# " <> ~t"no unit is built until the amount parses to a number and a unit is chosen"
  end

  defp unit_data_text({:ok, unit_data}) do
    inspect(unit_data, pretty: true, width: 60, limit: :infinity)
  end

  defp unit_data_text({:error, exception}) do
    Exception.message(exception)
  end
end
