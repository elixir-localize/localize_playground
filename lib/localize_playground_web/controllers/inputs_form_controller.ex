defmodule LocalizePlaygroundWeb.InputsFormController do
  @moduledoc """
  The plain-form page of the Inputs section, at `/inputs/form`.

  One input of each family — `<.number_input>`, `<.date_input>`,
  `<.money_input>` and `<.unit_input>` — sits in an ordinary HTML form
  that posts to the server, with no LiveView and no hooks. This is the
  other way the components are meant to be used: without their hooks
  each one is a plain text field, and the server parses whatever was
  typed with the locale the field was rendered in. The page shows what
  each field submitted and what its parser made of it.

  The page is rendered by `show/2` on a GET and by `create/2` on the
  form's POST.

  """

  use Phoenix.Controller, formats: [:html]

  import Plug.Conn

  alias Localize.Inputs.Date.Parser, as: DateParser
  alias Localize.Inputs.Number.Parser, as: NumberParser
  alias LocalizePlaygroundWeb.{Layouts, UiLocaleHook}
  alias Money.Input.Cast

  @default_locale "en"

  @fallback_currency :USD

  # The unit field's category; the picker offers its units.
  @unit_category "length"

  @max_text_length 200

  @doc """
  Renders the empty form.

  ### Arguments

  * `conn` is the `Plug.Conn` for the request.

  * `params` are the query parameters; `locale` sets the locale the
    fields render in.

  ### Returns

  * The `Plug.Conn` with the rendered page.

  """
  @spec show(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def show(conn, params) do
    render_form(conn, params, false)
  end

  @doc """
  Renders the form again with what the server parsed from the posted
  fields.

  ### Arguments

  * `conn` is the `Plug.Conn` for the request.

  * `params` are the posted form fields.

  ### Returns

  * The `Plug.Conn` with the rendered page.

  """
  @spec create(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def create(conn, params) do
    render_form(conn, params, true)
  end

  defp render_form(conn, params, submitted?) do
    {locale, language_tag, locale_error} = resolve_locale(text_param(params, "locale"))
    currency = locale_currency(language_tag)

    values = %{
      number: text_param(params, "number"),
      date: text_param(params, "date"),
      money: map_param(params, "money", ["amount", "currency"]),
      unit: map_param(params, "unit", ["amount", "unit"])
    }

    results =
      if submitted? do
        parse_all(values, language_tag, currency)
      end

    conn
    |> merge_assigns(Map.to_list(UiLocaleHook.ui_assigns(get_session(conn))))
    |> put_layout(html: {Layouts, :app})
    |> render(:show,
      live_action: :inputs_form,
      current_locale: locale_for_links(locale, locale_error),
      locale: locale,
      language_tag: language_tag,
      locale_error: locale_error,
      currency: currency,
      unit_category: @unit_category,
      values: values,
      results: results
    )
  end

  # Only a non-empty string is a value; a list or a map, which a forged
  # body can make of any field, is ignored.
  defp text_param(params, key) do
    case Map.fetch(params, key) do
      {:ok, text} when is_binary(text) and text != "" -> String.slice(text, 0, @max_text_length)
      _absent_or_not_text -> nil
    end
  end

  # A nested field (`money[amount]`) as a map of its text parts, or
  # `nil` when none of them was sent.
  defp map_param(params, key, parts) do
    case Map.fetch(params, key) do
      {:ok, %{} = nested} -> nested_parts(nested, parts)
      _absent_or_not_a_map -> nil
    end
  end

  defp nested_parts(nested, parts) do
    values = Map.new(parts, &{&1, text_param(nested, &1)})

    if Enum.all?(values, fn {_part, value} -> is_nil(value) end) do
      nil
    else
      values
    end
  end

  # The locale is validated once, here; the fields and the parsers are
  # handed the resulting language tag.
  defp resolve_locale(nil) do
    resolve_locale(@default_locale)
  end

  defp resolve_locale(locale) do
    case Localize.validate_locale(locale) do
      {:ok, language_tag} ->
        {locale, language_tag, nil}

      {:error, exception} ->
        {:ok, fallback} = Localize.validate_locale(@default_locale)
        {locale, fallback, Exception.message(exception)}
    end
  end

  defp locale_for_links(_locale, error) when is_binary(error) do
    @default_locale
  end

  defp locale_for_links(locale, nil) do
    locale
  end

  defp locale_currency(language_tag) do
    case Localize.Currency.currency_from_locale(language_tag) do
      {:ok, currency} when is_atom(currency) -> currency
      _no_currency -> @fallback_currency
    end
  end

  defp parse_all(values, language_tag, currency) do
    [
      {:number, values.number, number_result(values.number, language_tag)},
      {:date, values.date, date_result(values.date, language_tag)},
      {:money, values.money, money_result(values.money, language_tag, currency)},
      {:unit, values.unit, unit_result(values.unit, language_tag)}
    ]
  end

  defp number_result(nil, _language_tag) do
    nil
  end

  defp number_result(text, language_tag) do
    NumberParser.parse_number(text, locale: language_tag)
  end

  defp date_result(nil, _language_tag) do
    nil
  end

  defp date_result(text, language_tag) do
    DateParser.parse_date(text, locale: language_tag, calendar: Calendar.ISO)
  end

  defp money_result(nil, _language_tag, _currency) do
    nil
  end

  defp money_result(money, language_tag, currency) do
    Cast.cast(money, locale: language_tag, currency: currency)
  end

  defp unit_result(nil, _language_tag) do
    nil
  end

  defp unit_result(%{"amount" => amount, "unit" => unit}, language_tag) do
    case number_result(amount, language_tag) do
      {:ok, %Decimal{} = decimal} when is_binary(unit) -> Localize.Unit.new(decimal, unit)
      other -> other
    end
  end
end
