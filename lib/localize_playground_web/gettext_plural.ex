defmodule LocalizePlaygroundWeb.GettextPlural do
  @moduledoc """
  Custom `Gettext.Plural` adapter for the playground. Delegates to
  `Gettext.Plural` for known locales, but transparently strips the
  script/territory suffix so locales like `zh-Hans`, `zh-Hant`,
  `pt-BR`, `en-GB` etc. fall back to their language-only plural rules.
  """

  @behaviour Gettext.Plural

  @impl true
  def nplurals(locale) when is_binary(locale) do
    case plural_form(locale) do
      {:ok, plural_form} -> plural_form.nplurals
      :error -> raise Gettext.Plural.UnknownLocaleError, locale
    end
  end

  def nplurals(plural_info) do
    Gettext.Plural.nplurals(plural_info)
  end

  @impl true
  def plural(locale, count) when is_binary(locale) do
    case plural_form(locale) do
      {:ok, plural_form} -> Expo.PluralForms.index(plural_form, count)
      :error -> raise Gettext.Plural.UnknownLocaleError, locale
    end
  end

  def plural(plural_info, count) do
    Gettext.Plural.plural(plural_info, count)
  end

  # The locale's own plural form, else its language's. Gettext's adapter
  # contract is to raise `Gettext.Plural.UnknownLocaleError` when neither
  # is known, as `Gettext.Plural` itself does.
  defp plural_form(locale) do
    case Expo.PluralForms.plural_form(locale) do
      {:ok, plural_form} -> {:ok, plural_form}
      :error -> Expo.PluralForms.plural_form(base(locale))
    end
  end

  defp base(locale) do
    locale
    |> String.split(~r/[-_]/)
    |> hd()
  end
end
