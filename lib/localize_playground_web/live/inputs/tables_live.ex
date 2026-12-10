defmodule LocalizePlaygroundWeb.Inputs.TablesLive do
  @moduledoc """
  The cross-locale tables of the Inputs section: one input, every demo
  locale, side by side.

  * **Parse** — what `Localize.Inputs.Number.Parser.parse_number/2`
    reads from one string under each locale, its canonical wire form
    and the value formatted back in the locale.

  * **Format** — one canonical amount formatted in each locale.

  * **Locale** — the separators, minus sign and number system
    `Localize.Inputs.Number.Symbols.number_for_locale/1` gives the
    input hook for each locale.

  The money family has the same three tables for one currency:
  `Money.Input.Cast.cast/2` parses, as it does what `<.money_input>`
  submits, `Money.to_string/2` formats, and
  `Money.Input.Currency.currency_for_locale/2` gives the locale data,
  with the currency's symbol, its position and its ISO digits.

  The live action names the family and the table
  (`:inputs_number_parse` is the number family's parse table), so a
  family gets its tables by adding routes. The text being parsed or
  formatted, and the currency, are kept in the URL, so a table can be
  shared.

  """

  use LocalizePlaygroundWeb, :live_view

  import LocalizePlaygroundWeb.InputsComponents, only: [inputs_nav: 1]

  alias Localize.Inputs.Number.{Parser, Symbols}
  alias LocalizePlaygroundWeb.{NumberView, Params}
  alias Money.Input.{Cast, Currency}

  # The locales every table shows: a spread of decimal and grouping
  # separators, digit systems and writing directions.
  @demo_locales ~w(en en-GB en-IN de de-CH fr fr-CH es pt-BR it ja zh-Hans ar fa he ru sv pl)

  @default_input "1,234.56"
  @default_amount "1234567.89"

  # Longer text is cut before it is parsed, so one request cannot make
  # every locale's parser walk an arbitrarily long string.
  @max_text_length 200

  @canonical_amount ~r/\A-?[0-9]+(\.[0-9]+)?\z/

  # The money tables' currency when none is given and the locale the
  # page carries has none of its own.
  @fallback_currency :USD

  @tables %{
    inputs_number_parse: {:number, :parse},
    inputs_number_format: {:number, :format},
    inputs_number_locale: {:number, :locale},
    inputs_money_parse: {:money, :parse},
    inputs_money_format: {:money, :format},
    inputs_money_locale: {:money, :locale}
  }

  @impl true
  def mount(_params, _session, socket) do
    {family, table} = Map.fetch!(@tables, socket.assigns.live_action)

    socket =
      socket
      |> assign(:family, family)
      |> assign(:table, table)
      |> assign(:locales, demo_locales())
      |> assign(:currency_options, NumberView.currency_options())

    {:ok, socket}
  end

  @impl true
  def handle_params(params, _uri, socket) do
    locale = text_param(params, "locale", nil)

    socket =
      socket
      |> assign(:current_locale, locale)
      |> assign(:input, text_param(params, "input", @default_input))
      |> assign(:amount, text_param(params, "amount", @default_amount))
      |> assign(:currency, currency_param(params, locale))
      |> compute()

    {:noreply, socket}
  end

  @impl true
  def handle_event("update", params, socket) do
    query =
      params
      |> Map.take(["input", "amount", "currency"])
      |> Enum.filter(fn {_key, value} -> is_binary(value) end)
      |> maybe_put_locale(socket.assigns.current_locale)

    {:noreply, push_patch(socket, to: path(socket.assigns.family, socket.assigns.table, query))}
  end

  defp maybe_put_locale(query, locale) when is_binary(locale) do
    [{"locale", locale} | query]
  end

  defp maybe_put_locale(query, nil) do
    query
  end

  defp path(family, table, []) do
    "/inputs/#{family}/#{table}"
  end

  defp path(family, table, query) do
    "/inputs/#{family}/#{table}?" <> URI.encode_query(query)
  end

  defp text_param(params, key, default) do
    case Map.get(params, key) do
      text when is_binary(text) and text != "" -> String.slice(text, 0, @max_text_length)
      _other -> default
    end
  end

  # A known currency code from the query, else the currency of the
  # locale the page carries, so a link from the Money page in de-CH
  # opens on CHF.
  defp currency_param(params, locale) do
    case Params.known_currency(Map.get(params, "currency")) do
      {:ok, currency} -> currency
      :error -> locale_currency(locale)
    end
  end

  defp locale_currency(nil) do
    @fallback_currency
  end

  defp locale_currency(locale) do
    case Localize.validate_locale(locale) do
      {:ok, language_tag} -> territory_currency(language_tag)
      {:error, _exception} -> @fallback_currency
    end
  end

  defp territory_currency(language_tag) do
    case Localize.Currency.currency_from_locale(language_tag) do
      {:ok, currency} when is_atom(currency) -> currency
      _no_currency -> @fallback_currency
    end
  end

  # Each demo locale is validated once; the tables are built from the
  # language tags. A locale that does not validate is left out.
  defp demo_locales do
    for locale <- @demo_locales,
        {:ok, language_tag} <- [Localize.validate_locale(locale)] do
      {locale, language_tag, locale_name(language_tag)}
    end
  end

  # The locale's name in the UI locale the page is shown in.
  defp locale_name(language_tag) do
    case Localize.Locale.LocaleDisplay.display_name(language_tag) do
      {:ok, name} -> name
      {:error, _exception} -> nil
    end
  end

  defp compute(%{assigns: %{table: :parse}} = socket) do
    %{family: family, input: input, currency: currency} = socket.assigns

    rows =
      for {locale, language_tag, name} <- socket.assigns.locales do
        {locale, name, parse_row(family, input, language_tag, currency)}
      end

    assign(socket, :rows, rows)
  end

  defp compute(%{assigns: %{table: :format}} = socket) do
    %{family: family, currency: currency} = socket.assigns
    {amount_error, decimal} = canonical_decimal(socket.assigns.amount)

    rows =
      for {locale, language_tag, name} <- socket.assigns.locales do
        {locale, name, format_row(family, decimal, language_tag, currency)}
      end

    socket
    |> assign(:amount_error, amount_error)
    |> assign(:rows, rows)
  end

  defp compute(%{assigns: %{table: :locale}} = socket) do
    %{family: family, currency: currency} = socket.assigns

    rows =
      for {locale, language_tag, name} <- socket.assigns.locales do
        {locale, name, locale_row(family, language_tag, currency)}
      end

    assign(socket, :rows, rows)
  end

  defp parse_row(:number, input, language_tag, _currency) do
    input
    |> Parser.parse_number(locale: language_tag)
    |> parse_outcome(language_tag)
  end

  defp parse_row(:money, input, language_tag, currency) do
    input
    |> Cast.cast(locale: language_tag, currency: currency)
    |> parse_outcome(language_tag)
  end

  defp parse_outcome({:ok, %Decimal{} = value}, language_tag) do
    {:ok, Decimal.to_string(value, :normal), Parser.to_canonical(value),
     formatted(value, language_tag)}
  end

  defp parse_outcome({:ok, %Money{amount: amount, currency: currency} = money}, language_tag) do
    {:ok, "#{currency} #{Decimal.to_string(amount, :normal)}", Parser.to_canonical(amount),
     formatted(money, language_tag)}
  end

  defp parse_outcome({:ok, nil}, _language_tag) do
    :empty
  end

  defp parse_outcome({:error, reason}, _language_tag) do
    {:error, reason}
  end

  defp format_row(_family, nil, _language_tag, _currency) do
    nil
  end

  defp format_row(:number, decimal, language_tag, _currency) do
    Localize.Number.to_string(decimal, locale: language_tag)
  end

  defp format_row(:money, decimal, language_tag, currency) do
    case Money.new(currency, decimal) do
      %Money{} = money -> Money.to_string(money, locale: language_tag)
      {:error, reason} -> {:error, reason}
    end
  end

  defp locale_row(:number, language_tag, _currency) do
    Symbols.number_for_locale(language_tag)
  end

  defp locale_row(:money, language_tag, currency) do
    Currency.currency_for_locale(language_tag, currency: currency)
  end

  defp formatted(%Money{} = money, language_tag) do
    money
    |> Money.to_string(locale: language_tag)
    |> outcome_text()
  end

  defp formatted(value, language_tag) do
    value
    |> Localize.Number.to_string(locale: language_tag)
    |> outcome_text()
  end

  defp outcome_text({:ok, text}) do
    text
  end

  defp outcome_text({:error, reason}) do
    error_message(reason)
  end

  # Most errors are exceptions; `Money.to_string/2` can also return a
  # `{module, message}` pair.
  defp error_message(%{__exception__: true} = exception) do
    Exception.message(exception)
  end

  defp error_message({_module, message}) when is_binary(message) do
    message
  end

  defp error_message(reason) do
    inspect(reason)
  end

  # The format table takes the amount in canonical form: digits, an
  # optional sign and a period as the decimal separator, with no
  # grouping and no exponent, so an exponent cannot ask for an enormous
  # number. Decimal reads at most a few dozen digits; a longer amount
  # is reported rather than formatted.
  defp canonical_decimal(amount) do
    if Regex.match?(@canonical_amount, amount) do
      read_decimal(amount)
    else
      {:not_canonical, nil}
    end
  end

  defp read_decimal(amount) do
    case Decimal.parse(amount) do
      {%Decimal{} = decimal, ""} -> {nil, decimal}
      _too_long -> {:too_long, nil}
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <.inputs_nav current={@family} page={@table} locale={@current_locale} />

    <.section :if={@table == :parse} title={~t"Cross-locale parsing"}>
      <p :if={@family == :number} class="lp-muted lp-help-text">
        {raw(~t"The same text parsed under every locale with #{function = "<code>Localize.Inputs.Number.Parser.parse_number/2</code>"}: the decimal and grouping separators mean different things in each.")}
      </p>
      <p :if={@family == :money} class="lp-muted lp-help-text">
        {raw(~t"The same text parsed under every locale with #{function = "<code>Money.Input.Cast.cast/2</code>"}, as the money input's submission is: the separators mean different things in each, and a currency symbol or code in the text overrides the currency below.")}
      </p>
      <form phx-change="update" phx-submit="update" class="lp-form" autocomplete="off">
        <.field label={~t"Text to parse"} for="table-input" hint={~t"Try 1,234.56, 1.234,56, 1 234,56 or (1234.56)."}>
          <input id="table-input" name="input" type="text" value={@input} phx-debounce="300" />
        </.field>
        <.currency_field :if={@family == :money} currency={@currency} options={@currency_options} />
      </form>
    </.section>

    <.section :if={@table == :format} title={~t"Cross-locale formatting"}>
      <p :if={@family == :number} class="lp-muted lp-help-text">
        {raw(~t"The same amount formatted in every locale with #{function = "<code>Localize.Number.to_string/2</code>"}.")}
      </p>
      <p :if={@family == :money} class="lp-muted lp-help-text">
        {raw(~t"The same amount of one currency formatted in every locale with #{function = "<code>Money.to_string/2</code>"}: the symbol moves, and the digits follow the currency.")}
      </p>
      <form phx-change="update" phx-submit="update" class="lp-form" autocomplete="off">
        <.field label={~t"Amount"} for="table-amount" hint={~t"In canonical form: a period as the decimal separator and no grouping, such as 1234567.89."}>
          <input id="table-amount" name="amount" type="text" value={@amount} phx-debounce="300" />
        </.field>
        <.currency_field :if={@family == :money} currency={@currency} options={@currency_options} />
      </form>
      <div :if={@amount_error == :not_canonical} class="lp-error">
        {~t"The amount is not in canonical form, so nothing is formatted."}
      </div>
      <div :if={@amount_error == :too_long} class="lp-error">
        {~t"The amount has more digits than Decimal reads, so nothing is formatted."}
      </div>
    </.section>

    <.section :if={@table == :locale} title={~t"Locale number data"}>
      <p :if={@family == :number} class="lp-muted lp-help-text">
        {raw(~t"What #{function = "<code>Localize.Inputs.Number.Symbols.number_for_locale/1</code>"} gives the input hook for each locale.")}
      </p>
      <p :if={@family == :money} class="lp-muted lp-help-text">
        {raw(~t"What #{function = "<code>Money.Input.Currency.currency_for_locale/2</code>"} gives the money input's hook for each locale and the currency below.")}
      </p>
      <form :if={@family == :money} phx-change="update" phx-submit="update" class="lp-form" autocomplete="off">
        <.currency_field currency={@currency} options={@currency_options} />
      </form>
    </.section>

    <table class="lp-table lp-input-table">
      <thead>
        <tr>
          <th>{~t"Locale"}</th>
          <th :if={@table == :parse}>{~t"Parsed"}</th>
          <th :if={@table == :parse}>{~t"Canonical"}</th>
          <th :if={@table == :parse}>{~t"Formatted back"}</th>
          <th :if={@table == :format}>{~t"Formatted"}</th>
          <th :if={@table == :locale}>{~t"Decimal"}</th>
          <th :if={@table == :locale}>{~t"Group"}</th>
          <th :if={@table == :locale}>{~t"Minus"}</th>
          <th :if={@table == :locale}>{~t"Number system"}</th>
          <th :if={@table == :locale and @family == :money}>{~t"Symbol"}</th>
          <th :if={@table == :locale and @family == :money}>{~t"Position"}</th>
          <th :if={@table == :locale and @family == :money}>{~t"ISO digits"}</th>
        </tr>
      </thead>
      <tbody>
        <tr :for={{locale, name, result} <- @rows}>
          <td><code>{locale}</code> <span :if={name} class="lp-muted" dir="auto">{name}</span></td>
          <.parse_cells :if={@table == :parse} locale={locale} result={result} />
          <.format_cell :if={@table == :format} locale={locale} result={result} />
          <.locale_cells :if={@table == :locale} family={@family} result={result} />
        </tr>
      </tbody>
    </table>
    """
  end

  attr(:locale, :string, required: true)
  attr(:result, :any, required: true)

  defp parse_cells(%{result: {:ok, value, canonical, formatted}} = assigns) do
    assigns = assign(assigns, value: value, canonical: canonical, formatted: formatted)

    ~H"""
    <td><code>{@value}</code></td>
    <td><code>{@canonical}</code></td>
    <td><code lang={@locale} dir="auto">{@formatted}</code></td>
    """
  end

  defp parse_cells(%{result: :empty} = assigns) do
    ~H"""
    <td colspan="3" class="lp-muted">{~t"(empty)"}</td>
    """
  end

  defp parse_cells(%{result: {:error, reason}} = assigns) do
    assigns = assign(assigns, :message, error_message(reason))

    ~H"""
    <td colspan="3" class="lp-input-failed">{@message}</td>
    """
  end

  attr(:locale, :string, required: true)
  attr(:result, :any, required: true)

  defp format_cell(%{result: {:ok, text}} = assigns) do
    assigns = assign(assigns, :text, text)

    ~H"""
    <td><code lang={@locale} dir="auto">{@text}</code></td>
    """
  end

  defp format_cell(%{result: {:error, reason}} = assigns) do
    assigns = assign(assigns, :message, error_message(reason))

    ~H"""
    <td class="lp-input-failed">{@message}</td>
    """
  end

  defp format_cell(%{result: nil} = assigns) do
    ~H"""
    <td class="lp-muted">—</td>
    """
  end

  attr(:result, :any, required: true)

  attr(:family, :atom, required: true)

  defp locale_cells(%{result: {:ok, %Symbols{} = symbols}} = assigns) do
    assigns = assign(assigns, :symbols, symbols)

    ~H"""
    <td><.symbol text={@symbols.decimal} /></td>
    <td><.symbol text={@symbols.group} /></td>
    <td><.symbol text={@symbols.minus_sign} /></td>
    <td><code>{@symbols.number_system}</code></td>
    """
  end

  defp locale_cells(%{result: {:ok, %Currency{} = data}} = assigns) do
    assigns = assign(assigns, :data, data)

    ~H"""
    <td><.symbol text={@data.decimal} /></td>
    <td><.symbol text={@data.group} /></td>
    <td><.symbol text={@data.minus_sign} /></td>
    <td><code>{@data.number_system}</code></td>
    <td><.symbol text={@data.symbol} /></td>
    <td><code>{@data.symbol_position}</code></td>
    <td><code>{@data.iso_digits}</code></td>
    """
  end

  defp locale_cells(%{result: {:error, reason}} = assigns) do
    assigns = assign(assigns, :message, error_message(reason))

    ~H"""
    <td colspan={locale_columns(@family)} class="lp-input-failed">{@message}</td>
    """
  end

  defp locale_columns(:money) do
    7
  end

  defp locale_columns(_family) do
    4
  end

  attr(:currency, :atom, required: true)
  attr(:options, :list, required: true)

  defp currency_field(assigns) do
    ~H"""
    <.field label={~t"Currency"} for="table-currency">
      <select id="table-currency" name="currency">
        <option :for={code <- @options} value={code} selected={code == Atom.to_string(@currency)}>{code}</option>
      </select>
    </.field>
    """
  end

  attr(:text, :any, required: true)

  # A separator is shown with its code points, since a narrow no-break
  # space or a direction mark cannot be told apart by eye.
  defp symbol(%{text: text} = assigns) when is_binary(text) do
    assigns = assign(assigns, :code_points, code_points(text))

    ~H"""
    <code class="lp-input-symbol">{@text}</code> <span class="lp-muted">{@code_points}</span>
    """
  end

  defp symbol(assigns) do
    ~H"""
    <span class="lp-muted">—</span>
    """
  end

  defp code_points(text) do
    text
    |> String.to_charlist()
    |> Enum.map_join(" ", &code_point/1)
  end

  defp code_point(code_point) do
    hex =
      code_point
      |> Integer.to_string(16)
      |> String.pad_leading(4, "0")

    "U+" <> hex
  end
end
