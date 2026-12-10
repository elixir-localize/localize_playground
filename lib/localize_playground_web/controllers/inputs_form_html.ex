defmodule LocalizePlaygroundWeb.InputsFormHTML do
  @moduledoc """
  The template of the plain-form page, rendered by
  `LocalizePlaygroundWeb.InputsFormController`.

  """

  use LocalizePlaygroundWeb, :html

  import Localize.Inputs.Number.Components, only: [number_input: 1, unit_input: 1]
  import Localize.Inputs.Date.Components, only: [date_input: 1]
  import Money.Input.Components, only: [money_input: 1]
  import LocalizePlaygroundWeb.InputsComponents, only: [inputs_nav: 1, parse_result: 1]

  alias LocalizePlaygroundWeb.NumberView

  @form_code """
  <.form :let={f} for={@form} action={~p"/orders"}>
    <.number_input form={f} field={:quantity} locale={@locale} js={false} />
    <.date_input form={f} field={:delivery_on} locale={@locale} js={false} />
    <.money_input form={f} field={:price} locale={@locale} js={false} />
    <.unit_input form={f} field={:length} category="length" locale={@locale} js={false} />
  </.form>\
  """

  @doc """
  Renders the plain-form page.

  ### Arguments

  * `assigns` holds the locale, its validated language tag, the
    submitted values and, after a POST, what the server parsed from
    them.

  ### Returns

  * The rendered page.

  """
  def show(assigns) do
    ~H"""
    <.inputs_nav current={:form} locale={@current_locale} />

    <.form :let={_form} for={%{}} action="/inputs/form" class="lp-form" autocomplete="off">
      <.section title={~t"Plain form"}>
        <p class="lp-muted lp-help-text">
          {~t"One input of each family in an ordinary HTML form posted to the server, with no LiveView and no hooks. Without its hook each field is a plain text field: type in the locale's format, submit, and the server parses what you typed with the same locale."}
        </p>

        <pre class="lp-export"><code>{form_code()}</code></pre>

        <div class="lp-dt-top">
          <.field label={~t"Locale"} for="locale" hint={~t"Submit the form to render the fields in another locale."}>
            <input id="locale" name="locale" type="text" list="form-locales" value={@locale} />
            <datalist id="form-locales">
              <option :for={l <- NumberView.locale_options()} value={l}></option>
            </datalist>
          </.field>
        </div>

        <div :if={@locale_error} class="lp-error">
          <strong>{~t"Error:"}</strong> {@locale_error} {~t"The fields render in en."}
        </div>

        <.field label={~t"Number"} for="number">
          <.number_input name="number" id="number" js={false} value={@values.number} locale={@language_tag} class="lp-number-input" />
        </.field>

        <.field label={~t"Date"} for="date">
          <.date_input name="date" id="date" js={false} value={@values.date} locale={@language_tag} />
        </.field>

        <.field label={~t"Amount"} for="money_amount">
          <.money_input
            form={nil}
            field={:money}
            js={false}
            value={@values.money}
            locale={@language_tag}
            default_currency={@currency}
          />
        </.field>

        <.field label={~t"Amount and unit"} for="unit-amount">
          <.unit_input
            name="unit"
            id="unit"
            js={false}
            category={@unit_category}
            value={@values.unit}
            locale={@language_tag}
            class="lp-unit-input"
            input_class="lp-number-input"
          />
        </.field>

        <button type="submit" class="lp-secondary-btn">{~t"Submit"}</button>
      </.section>

      <.section title={~t"What the server parses"}>
        <p :if={is_nil(@results)} class="lp-muted">{~t"Submit the form to see what the server parses."}</p>

        <dl :if={@results} class="lp-meta-table">
          <.result :for={{field, submitted, result} <- @results} field={field} submitted={submitted} result={result} />
        </dl>
      </.section>
    </.form>
    """
  end

  defp form_code do
    @form_code
  end

  attr(:field, :atom, required: true)
  attr(:submitted, :any, required: true)
  attr(:result, :any, required: true)

  defp result(assigns) do
    assigns = assign(assigns, :call, parser_call(assigns.field))

    ~H"""
    <dt><code>{@field}</code></dt>
    <dd>
      <code>{inspect(@submitted)}</code>
      <code class="lp-input-call">{@call}</code>
      <.parse_result :if={@result} result={@result} />
      <span :if={is_nil(@result)} class="lp-muted">{~t"Nothing was submitted."}</span>
    </dd>
    """
  end

  defp parser_call(:number) do
    "Localize.Inputs.Number.Parser.parse_number/2"
  end

  defp parser_call(:date) do
    "Localize.Inputs.Date.Parser.parse_date/2"
  end

  defp parser_call(:money) do
    "Money.Input.Cast.cast/2"
  end

  defp parser_call(:unit) do
    "Localize.Inputs.Number.Parser.parse_number/2, then Localize.Unit.new/2"
  end
end
