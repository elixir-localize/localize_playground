defmodule LocalizePlaygroundWeb.Inputs.MoneyLive do
  @moduledoc """
  Money page of the Inputs section — exercises the `ex_money_input`
  component `<.money_input>`, with or without its embedded
  `<.currency_picker>`.

  A locale and a default currency drive the field. The page shows
  what the browser submits, the `Money` that
  `Money.Input.Cast.cast/2` makes of it, the amount formatted back in
  the locale, what `Money.Input.Validator.validate_money/2` says, and
  the locale data the hook reads from the field's `data-` attributes.

  A form sets the component's `:formatter_options`, one control per
  option of `Money.Input.FormatterOptions` (read by
  `LocalizePlaygroundWeb.FormatterOptionsView`), and the page shows
  what `Money.Input.FormatterOptions.validate/1` and `encode/1` make of
  them.

  The page state lives in the URL under the parameter names the
  retired money playgrounds used (`locale`, `default_currency`,
  `picker`, `preferred`, `money_input[amount]`,
  `money_input[currency]` and the `fo_` formatter options), so their
  links keep their values when they redirect here.

  """

  use LocalizePlaygroundWeb, :live_view

  import Money.Input.Components, only: [money_input: 1]

  import LocalizePlaygroundWeb.InputsComponents,
    only: [inputs_nav: 1, parse_result: 1, validation_result: 1]

  alias LocalizePlaygroundWeb.{FormatterOptionsView, NumberView}
  alias Money.Input.{Cast, Currency, FormatterOptions, Validator}

  @default_locale "en"

  @fallback_currency :USD

  @max_text_length 200

  # Enough preferred currencies to pin a handful to the top of the
  # picker; a longer list is cut.
  @max_preferred 10

  # The `:allow_decimal_padding` choices: the three named settings and
  # the decimals a caller most often pads to.
  @padding_choices ["true", "false", "floats", "1", "2", "3", "4"]

  @impl true
  def mount(_params, _session, socket) do
    socket =
      socket
      |> assign(:locale_options, NumberView.locale_options())
      |> assign(:currency_options, NumberView.currency_options())

    {:ok, socket}
  end

  @impl true
  def handle_params(params, _uri, socket) do
    socket =
      socket
      |> put_locale(text_param(params, "locale") || @default_locale)
      |> assign_currency(text_param(params, "default_currency"))
      |> assign(:picker, Map.get(params, "picker") == "1")
      |> assign(:preferred, preferred_currencies(text_param(params, "preferred")))
      |> assign(:preferred_text, text_param(params, "preferred") || "")
      |> assign(:submitted, submitted_money(params))
      |> assign(:formatter_query, FormatterOptionsView.query(params))
      |> assign(:formatter_options, FormatterOptionsView.from_params(params))
      |> compute()

    {:noreply, socket}
  end

  # A changed locale drops the default currency and the picked one, so
  # the field follows the new locale's currency (CHF for de-CH, JPY
  # for ja) rather than keeping the old locale's.
  @impl true
  def handle_event("update", params, socket) do
    locale = text_param(params, "locale") || socket.assigns.locale
    locale_changed? = locale != socket.assigns.locale

    query =
      %{
        "locale" => locale,
        "default_currency" =>
          unless_changed(text_param(params, "default_currency"), locale_changed?),
        "picker" => picker_param(params),
        "preferred" => text_param(params, "preferred"),
        "money_input" => money_query(params, locale_changed?)
      }
      |> Enum.reject(fn {_key, value} -> is_nil(value) end)
      |> Map.new()
      |> Map.merge(FormatterOptionsView.query(params))

    {:noreply, push_patch(socket, to: "/inputs/money?" <> Plug.Conn.Query.encode(query))}
  end

  # Only a non-empty string is a value; a list or a map, which a forged
  # query can make of any parameter, is ignored.
  defp text_param(params, key) do
    case Map.fetch(params, key) do
      {:ok, text} when is_binary(text) and text != "" -> String.slice(text, 0, @max_text_length)
      _absent_or_not_text -> nil
    end
  end

  defp money_params(params) do
    case Map.fetch(params, "money_input") do
      {:ok, %{} = money} -> money
      _absent_or_not_a_map -> %{}
    end
  end

  defp money_query(params, locale_changed?) do
    money = money_params(params)
    amount = text_param(money, "amount")
    currency = unless_changed(text_param(money, "currency"), locale_changed?)

    %{"amount" => amount, "currency" => currency}
    |> Enum.reject(fn {_key, value} -> is_nil(value) end)
    |> Map.new()
    |> nil_if_empty()
  end

  defp unless_changed(_value, true = _locale_changed?) do
    nil
  end

  defp unless_changed(value, false = _locale_changed?) do
    value
  end

  defp picker_param(%{"picker" => "1"}) do
    "1"
  end

  defp picker_param(_params) do
    nil
  end

  defp nil_if_empty(map) when map_size(map) == 0 do
    nil
  end

  defp nil_if_empty(map) do
    map
  end

  # The submitted field as the component names it, or `nil` before the
  # amount has been touched.
  defp submitted_money(params) do
    money = money_params(params)
    amount = text_param(money, "amount")

    if is_nil(amount) do
      nil
    else
      %{"amount" => amount, "currency" => text_param(money, "currency")}
    end
  end

  # A currency code is matched against the codes Localize knows, so no
  # atom is made from the parameter.
  defp known_currency(text) do
    case LocalizePlaygroundWeb.Params.known_currency(text) do
      {:ok, currency} -> currency
      :error -> nil
    end
  end

  defp preferred_currencies(nil) do
    []
  end

  defp preferred_currencies(text) do
    text
    |> String.split(",")
    |> Enum.map(&known_currency/1)
    |> Enum.reject(&is_nil/1)
    |> Enum.uniq()
    |> Enum.take(@max_preferred)
  end

  # The locale is validated once, here; the component and the cast are
  # handed the resulting language tag.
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

  # The default currency is the one given when Localize knows it, and
  # the locale's own currency otherwise.
  defp assign_currency(socket, text) do
    currency = known_currency(text) || locale_currency(socket.assigns.language_tag)
    assign(socket, :default_currency, currency)
  end

  defp locale_currency(language_tag) do
    case Localize.Currency.currency_from_locale(language_tag) do
      {:ok, currency} when is_atom(currency) -> currency
      _no_currency -> @fallback_currency
    end
  end

  defp compute(socket) do
    language_tag = socket.assigns.language_tag
    currency = socket.assigns.default_currency

    assign(socket,
      locale_data: locale_data(language_tag, currency),
      outcome: outcome(socket.assigns.submitted, language_tag, currency),
      formatter_result: formatter_result(socket.assigns.formatter_options)
    )
  end

  defp locale_data(language_tag, currency) do
    case Currency.currency_for_locale(language_tag, currency: currency) do
      {:ok, data} -> data
      {:error, exception} -> exception
    end
  end

  # What the library makes of the options: `validate/1` names the
  # first one it refuses, and `encode/1` is the `data-formatter-options`
  # JSON the hook reads, without the entries it left out.
  defp formatter_result([]) do
    nil
  end

  defp formatter_result(options) do
    %{validation: FormatterOptions.validate(options), encoded: FormatterOptions.encode(options)}
  end

  defp outcome(nil, _language_tag, _currency) do
    nil
  end

  defp outcome(submitted, language_tag, currency) do
    cast = Cast.cast(submitted, locale: language_tag, currency: currency)

    %{
      submitted: submitted,
      cast: cast,
      formatted: formatted(cast, language_tag, []),
      number_only: formatted(cast, language_tag, currency_symbol: :none),
      validation: validate(cast)
    }
  end

  defp formatted({:ok, %Money{} = money}, language_tag, options) do
    Money.to_string(money, [locale: language_tag] ++ options)
  end

  defp formatted(_cast, _language_tag, _options) do
    nil
  end

  defp validate({:ok, %Money{} = money}) do
    Validator.validate_money(money)
  end

  defp validate({:ok, nil}) do
    :ok
  end

  defp validate({:error, _exception}) do
    :not_parsed
  end

  @impl true
  def render(assigns) do
    ~H"""
    <.inputs_nav current={:money} locale={@locale} />

    <form phx-change="update" phx-submit="update" class="lp-form" autocomplete="off">
      <.section title={~t"Money input"}>
        <p class="lp-muted lp-help-text">
          {~t"An amount field formatted as you type in the locale's number format, with the currency's symbol beside it. With the picker on, the symbol opens a searchable list of currencies. The field submits the amount and the currency code."}
        </p>

        <div class="lp-dt-top">
          <.field label={~t"Locale"} for="locale">
            <input id="locale" name="locale" type="text" list="input-locales" value={@locale} phx-debounce="300" />
            <datalist id="input-locales">
              <option :for={l <- @locale_options} value={l}></option>
            </datalist>
          </.field>

          <.field label={~t"Default currency"} for="default_currency">
            <select id="default_currency" name="default_currency">
              <option
                :for={code <- @currency_options}
                value={code}
                selected={Atom.to_string(@default_currency) == code}
              >
                {code}
              </option>
            </select>
          </.field>

          <.field label={~t"Preferred currencies"} for="preferred">
            <input
              id="preferred"
              name="preferred"
              type="text"
              value={@preferred_text}
              placeholder="USD, EUR, GBP, JPY"
              phx-debounce="blur"
            />
          </.field>
        </div>

        <label class="lp-checkbox">
          <input type="checkbox" name="picker" value="1" checked={@picker} />
          {~t"Embed the currency picker in the field"}
        </label>

        <div :if={@locale_error} class="lp-error">
          <strong>{~t"Error:"}</strong> {@locale_error} {~t"The field renders in en."}
        </div>
      </.section>

      <.section title={~t"Formatter options"}>
        <p class="lp-muted lp-help-text">
          {raw(~t"Each control sets one entry of the component's #{attribute = "<code>:formatter_options</code>"}, which change how the field behaves while you type, not what it submits. Leave a control blank for the hook's default.")}
        </p>

        <div class="lp-dt-top lp-formatter-options">
          <.formatter_control
            :for={{option, kind} <- FormatterOptionsView.controls()}
            option={option}
            kind={kind}
            value={Map.get(@formatter_query, "fo_#{option}", "")}
          />
        </div>

        <dl :if={@formatter_result} class="lp-meta-table">
          <dt>{~t"Given"}</dt>
          <dd><code>{inspect(@formatter_options)}</code></dd>
          <dt><code>FormatterOptions.validate/1</code></dt>
          <dd><.parse_result result={@formatter_result.validation} /></dd>
          <dt><code>data-formatter-options</code></dt>
          <dd><code>{@formatter_result.encoded}</code></dd>
        </dl>
      </.section>

      <.section title={~t"Component"}>
        <pre class="lp-export"><code>{component_code(@locale, @default_currency, @picker, @preferred, @formatter_options)}</code></pre>

        <.field label={~t"Amount"} for="money_input_amount">
          <.money_input
            form={nil}
            field={:money_input}
            value={@submitted}
            locale={@language_tag}
            default_currency={@default_currency}
            currency_picker={@picker}
            preferred_currencies={@preferred}
            formatter_options={@formatter_options}
          />
        </.field>
      </.section>

      <.section title={~t"What the server reads"}>
        <p :if={is_nil(@outcome)} class="lp-muted">{~t"Type an amount to see what the server reads."}</p>
        <.outcome :if={@outcome} outcome={@outcome} locale={@locale} currency={@default_currency} />
      </.section>

      <.section title={~t"Resolved locale data"}>
        <p class="lp-muted lp-help-text">
          {~t"What Money.Input.Currency.currency_for_locale/2 returns for this locale and currency: the data the hook reads from the field's data attributes."}
        </p>
        <pre class="lp-export"><code>{inspect(@locale_data, pretty: true)}</code></pre>
      </.section>
    </form>
    """
  end

  attr(:option, :atom, required: true)
  attr(:kind, :any, required: true)
  attr(:value, :string, required: true)

  # Choices are sent as the text `FormatterOptionsView.from_params/1`
  # reads; a character or a step is typed.
  defp formatter_control(%{kind: kind} = assigns) when kind in [:character, :step] do
    assigns = assign(assigns, name: "fo_#{assigns.option}", hint: formatter_hint(kind))

    ~H"""
    <.field label={Atom.to_string(@option)} for={@name} hint={@hint}>
      <input id={@name} name={@name} type="text" value={@value} phx-debounce="300" />
    </.field>
    """
  end

  defp formatter_control(assigns) do
    assigns =
      assign(assigns, name: "fo_#{assigns.option}", choices: formatter_choices(assigns.kind))

    ~H"""
    <.field label={Atom.to_string(@option)} for={@name}>
      <select id={@name} name={@name}>
        <option value="" selected={@value == ""}>{~t"Default"}</option>
        <option :for={choice <- @choices} value={choice} selected={@value == choice}>{choice}</option>
      </select>
    </.field>
    """
  end

  defp formatter_choices(:boolean) do
    ["true", "false"]
  end

  defp formatter_choices(:padding) do
    @padding_choices
  end

  defp formatter_choices({:enum, values}) do
    Enum.map(values, &Atom.to_string/1)
  end

  defp formatter_hint(:character) do
    ~t"One punctuation mark or symbol; none turns it off."
  end

  defp formatter_hint(:step) do
    ~t"A positive number, or progressive."
  end

  attr(:outcome, :map, required: true)
  attr(:locale, :string, required: true)
  attr(:currency, :atom, required: true)

  defp outcome(assigns) do
    ~H"""
    <dl class="lp-meta-table">
      <dt>{~t"Submitted"}</dt>
      <dd><code>{inspect(@outcome.submitted)}</code></dd>
      <dt>{~t"Cast"}</dt>
      <dd>
        <code class="lp-input-call">{cast_call(@outcome.submitted, @locale, @currency)}</code>
        <.parse_result result={@outcome.cast} />
      </dd>
      <dt :if={@outcome.formatted}>{~t"Formatted"}</dt>
      <dd :if={@outcome.formatted}><.parse_result result={@outcome.formatted} /></dd>
      <dt :if={@outcome.number_only}>{~t"Number only"}</dt>
      <dd :if={@outcome.number_only}><.parse_result result={@outcome.number_only} /></dd>
      <dt>{~t"Validation"}</dt>
      <dd><.validation_result validation={@outcome.validation} /></dd>
    </dl>
    """
  end

  defp cast_call(submitted, locale, currency) do
    "Money.Input.Cast.cast(#{inspect(submitted)}, locale: #{inspect(locale)}, currency: #{inspect(currency)})"
  end

  defp component_code(locale, currency, picker, preferred, formatter_options) do
    attributes =
      [
        "  form={@form}",
        "  field={:price}",
        "  locale=#{inspect(locale)}",
        "  default_currency={#{inspect(currency)}}",
        picker_attribute(picker),
        preferred_attribute(picker, preferred),
        FormatterOptionsView.heex_attribute(formatter_options)
      ]
      |> Enum.reject(&is_nil/1)

    "<.money_input\n" <> Enum.join(attributes, "\n") <> "\n/>"
  end

  defp picker_attribute(true) do
    "  currency_picker={true}"
  end

  defp picker_attribute(false) do
    nil
  end

  defp preferred_attribute(true, [_ | _] = preferred) do
    "  preferred_currencies={#{inspect(preferred)}}"
  end

  defp preferred_attribute(_picker, _preferred) do
    nil
  end
end
