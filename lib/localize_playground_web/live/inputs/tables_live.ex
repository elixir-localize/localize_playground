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

  The live action names the family and the table
  (`:inputs_number_parse` is the number family's parse table), so a
  family gets its tables by adding routes. The text being parsed or
  formatted is kept in the URL, so a table can be shared.

  """

  use LocalizePlaygroundWeb, :live_view

  import LocalizePlaygroundWeb.InputsComponents, only: [inputs_nav: 1]

  alias Localize.Inputs.Number.{Parser, Symbols}

  # The locales every table shows: a spread of decimal and grouping
  # separators, digit systems and writing directions.
  @demo_locales ~w(en en-GB en-IN de de-CH fr fr-CH es pt-BR it ja zh-Hans ar fa he ru sv pl)

  @default_input "1,234.56"
  @default_amount "1234567.89"

  # Longer text is cut before it is parsed, so one request cannot make
  # every locale's parser walk an arbitrarily long string.
  @max_text_length 200

  @canonical_amount ~r/\A-?[0-9]+(\.[0-9]+)?\z/

  @tables %{
    inputs_number_parse: {:number, :parse},
    inputs_number_format: {:number, :format},
    inputs_number_locale: {:number, :locale}
  }

  @impl true
  def mount(_params, _session, socket) do
    {family, table} = Map.fetch!(@tables, socket.assigns.live_action)

    socket =
      socket
      |> assign(:family, family)
      |> assign(:table, table)
      |> assign(:locales, demo_locales())

    {:ok, socket}
  end

  @impl true
  def handle_params(params, _uri, socket) do
    socket =
      socket
      |> assign(:current_locale, text_param(params, "locale", nil))
      |> assign(:input, text_param(params, "input", @default_input))
      |> assign(:amount, text_param(params, "amount", @default_amount))
      |> compute()

    {:noreply, socket}
  end

  @impl true
  def handle_event("update", params, socket) do
    query =
      params
      |> Map.take(["input", "amount"])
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
    input = socket.assigns.input

    rows =
      for {locale, language_tag, name} <- socket.assigns.locales do
        {locale, name, parse_row(input, language_tag)}
      end

    assign(socket, :rows, rows)
  end

  defp compute(%{assigns: %{table: :format}} = socket) do
    {amount_error, decimal} = canonical_decimal(socket.assigns.amount)

    rows =
      for {locale, language_tag, name} <- socket.assigns.locales do
        {locale, name, format_row(decimal, language_tag)}
      end

    socket
    |> assign(:amount_error, amount_error)
    |> assign(:rows, rows)
  end

  defp compute(%{assigns: %{table: :locale}} = socket) do
    rows =
      for {locale, language_tag, name} <- socket.assigns.locales do
        {locale, name, Symbols.number_for_locale(language_tag)}
      end

    assign(socket, :rows, rows)
  end

  defp parse_row(input, language_tag) do
    case Parser.parse_number(input, locale: language_tag) do
      {:ok, %Decimal{} = value} ->
        {:ok, value, Parser.to_canonical(value), formatted(value, language_tag)}

      {:ok, nil} ->
        :empty

      {:error, exception} ->
        {:error, exception}
    end
  end

  defp format_row(nil, _language_tag) do
    nil
  end

  defp format_row(decimal, language_tag) do
    Localize.Number.to_string(decimal, locale: language_tag)
  end

  defp formatted(value, language_tag) do
    case Localize.Number.to_string(value, locale: language_tag) do
      {:ok, text} -> text
      {:error, exception} -> Exception.message(exception)
    end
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
      <p class="lp-muted lp-help-text">
        {raw(~t"The same text parsed under every locale with #{function = "<code>Localize.Inputs.Number.Parser.parse_number/2</code>"}: the decimal and grouping separators mean different things in each.")}
      </p>
      <form phx-change="update" phx-submit="update" class="lp-form" autocomplete="off">
        <.field label={~t"Text to parse"} for="table-input" hint={~t"Try 1,234.56, 1.234,56, 1 234,56 or (1234.56)."}>
          <input id="table-input" name="input" type="text" value={@input} phx-debounce="300" />
        </.field>
      </form>
    </.section>

    <.section :if={@table == :format} title={~t"Cross-locale formatting"}>
      <p class="lp-muted lp-help-text">
        {raw(~t"The same amount formatted in every locale with #{function = "<code>Localize.Number.to_string/2</code>"}.")}
      </p>
      <form phx-change="update" phx-submit="update" class="lp-form" autocomplete="off">
        <.field label={~t"Amount"} for="table-amount" hint={~t"In canonical form: a period as the decimal separator and no grouping, such as 1234567.89."}>
          <input id="table-amount" name="amount" type="text" value={@amount} phx-debounce="300" />
        </.field>
      </form>
      <div :if={@amount_error == :not_canonical} class="lp-error">
        {~t"The amount is not in canonical form, so nothing is formatted."}
      </div>
      <div :if={@amount_error == :too_long} class="lp-error">
        {~t"The amount has more digits than Decimal reads, so nothing is formatted."}
      </div>
    </.section>

    <.section :if={@table == :locale} title={~t"Locale number data"}>
      <p class="lp-muted lp-help-text">
        {raw(~t"What #{function = "<code>Localize.Inputs.Number.Symbols.number_for_locale/1</code>"} gives the input hook for each locale.")}
      </p>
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
        </tr>
      </thead>
      <tbody>
        <tr :for={{locale, name, result} <- @rows}>
          <td><code>{locale}</code> <span :if={name} class="lp-muted" dir="auto">{name}</span></td>
          <.parse_cells :if={@table == :parse} locale={locale} result={result} />
          <.format_cell :if={@table == :format} locale={locale} result={result} />
          <.locale_cells :if={@table == :locale} result={result} />
        </tr>
      </tbody>
    </table>
    """
  end

  attr(:locale, :string, required: true)
  attr(:result, :any, required: true)

  defp parse_cells(%{result: {:ok, value, canonical, formatted}} = assigns) do
    assigns =
      assign(assigns,
        value: Decimal.to_string(value, :normal),
        canonical: canonical,
        formatted: formatted
      )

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

  defp parse_cells(%{result: {:error, exception}} = assigns) do
    assigns = assign(assigns, :message, Exception.message(exception))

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

  defp format_cell(%{result: {:error, exception}} = assigns) do
    assigns = assign(assigns, :message, Exception.message(exception))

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

  defp locale_cells(%{result: {:ok, %Symbols{} = symbols}} = assigns) do
    assigns = assign(assigns, :symbols, symbols)

    ~H"""
    <td><.symbol text={@symbols.decimal} /></td>
    <td><.symbol text={@symbols.group} /></td>
    <td><.symbol text={@symbols.minus_sign} /></td>
    <td><code>{@symbols.number_system}</code></td>
    """
  end

  defp locale_cells(%{result: {:error, exception}} = assigns) do
    assigns = assign(assigns, :message, Exception.message(exception))

    ~H"""
    <td colspan="4" class="lp-input-failed">{@message}</td>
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
