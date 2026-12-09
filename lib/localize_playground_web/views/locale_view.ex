defmodule LocalizePlaygroundWeb.LocaleView do
  @moduledoc """
  Pure helpers for the Locales tab: lists of languages/scripts/territories,
  per-language filtering, Unicode U-extension metadata, and canonical
  locale string assembly.
  """

  alias LocalizePlaygroundWeb.Params

  use Gettext, backend: LocalizePlaygroundWeb.Gettext

  # Each title / description is wrapped in `gettext_noop/1` so the msgid
  # is extracted by `mix gettext.extract`. The template calls
  # `gettext/1` at render time with the stored string for the actual
  # runtime translation.
  @u_extensions [
    {:ca, gettext_noop("Calendar"),
     gettext_noop(
       "Calendar system used for date interpretation — e.g. Gregorian, Buddhist, Hebrew."
     )},
    {:cf, gettext_noop("Currency format"),
     gettext_noop(
       "Format style for currencies: :standard or :account (parentheses for negatives)."
     )},
    {:cu, gettext_noop("Currency"),
     gettext_noop("Default currency for money formatting (ISO 4217 code).")},
    {:em, gettext_noop("Emoji presentation"),
     gettext_noop("emoji / text / default — how ambiguous glyphs render.")},
    {:fw, gettext_noop("First day of week"),
     gettext_noop("Which weekday starts a week — sun / mon / tue ... / sat.")},
    {:hc, gettext_noop("Hour cycle"), gettext_noop("Clock style: h11 / h12 / h23 / h24.")},
    {:lb, gettext_noop("Line break"),
     gettext_noop("loose / normal / strict line-breaking style.")},
    {:lw, gettext_noop("Word break"),
     gettext_noop("normal / breakall / keepall / phrase word-break style.")},
    {:ms, gettext_noop("Measurement system"), gettext_noop("metric / ussystem / uksystem.")},
    {:mu, gettext_noop("Measurement unit"),
     gettext_noop("Unit of length used in unit-aware messages.")},
    {:nu, gettext_noop("Number system"),
     gettext_noop("Numeral system for digits — latn / arab / thai / hans …")},
    {:rg, gettext_noop("Region override"),
     gettext_noop("Override the region for region-specific data (e.g. en-u-rg-gbzzzz).")},
    {:sd, gettext_noop("Subdivision"),
     gettext_noop("Region subdivision identifier (shown next to its localized name).")},
    {:ss, gettext_noop("Suppress segmentation"),
     gettext_noop("none / standard — suppress word-segmentation exceptions.")},
    {:tz, gettext_noop("Time zone"),
     gettext_noop(
       "Short UN/LOCODE-style time-zone identifier (shown next to its IANA/Olson name)."
     )}
  ]

  @collation_extensions [
    # Select/text fields first
    {:co, gettext_noop("Collation"),
     gettext_noop("Sort-order variant — e.g. phonebook, pinyin, stroke, traditional.")},
    {:ka, gettext_noop("Ignore accents"),
     gettext_noop("Strip accents while sorting — noignore / shifted.")},
    {:kf, gettext_noop("Case-first sort"),
     gettext_noop("Put uppercase or lowercase first — upper / lower / false.")},
    {:kr, gettext_noop("Reordering"), gettext_noop("Custom script-reordering list.")},
    {:ks, gettext_noop("Sort strength"),
     gettext_noop("level1 / level2 / level3 / level4 / identical.")},
    {:kv, gettext_noop("Variable top"),
     gettext_noop(
       "Script below which characters are variable — punct / space / symbol / currency."
     )},
    # Boolean (checkbox) fields together at the bottom
    {:kb, gettext_noop("Backward second-level sort"),
     gettext_noop("Sort accents right-to-left — true / false.")},
    {:kc, gettext_noop("Case-level sort"),
     gettext_noop("Include case differences — true / false.")},
    {:kh, gettext_noop("Hiragana-quaternary"),
     gettext_noop("Distinguish hiragana vs katakana — true / false.")},
    {:kk, gettext_noop("Normalization"),
     gettext_noop("Unicode-normalize strings before sorting — true / false.")},
    {:kn, gettext_noop("Numeric sort"),
     gettext_noop("Treat digit runs as numbers — true / false.")}
  ]

  @doc """
  Returns the list of general U-extension specs in display order.
  Each entry is `{key_atom, title, description}`.
  """
  @spec u_extensions() :: [{atom(), String.t(), String.t()}]
  def u_extensions, do: @u_extensions

  @doc """
  Returns the list of collation-related U-extension specs in display
  order. Each entry is `{key_atom, title, description}`.
  """
  @spec collation_extensions() :: [{atom(), String.t(), String.t()}]
  def collation_extensions, do: @collation_extensions

  @doc """
  Returns all U-extension specs (general and collation) concatenated,
  used when seeding extensions from a locale.
  """
  @spec all_u_extensions() :: [{atom(), String.t(), String.t()}]
  def all_u_extensions, do: @u_extensions ++ @collation_extensions

  # Maps our U-extension atoms to the CLDR `locale_display_names[:keys]`
  # atoms that carry the localized key label. Matches
  # `Localize.Locale.LocaleDisplay.U.@field_to_display_key`.
  @field_to_cldr_key %{
    ca: :calendar,
    co: :collation,
    cu: :currency,
    nu: :numbers,
    tz: :timezone,
    ks: :col_strength,
    ka: :col_alternate,
    kb: :col_backwards,
    kc: :col_case_level,
    kf: :col_case_first,
    kh: :col_normalization,
    kk: :col_normalization,
    kn: :col_numeric,
    kr: :col_reorder
  }

  @doc """
  Returns the CLDR-localized key title for a U-extension when one
  exists for the given UI locale; otherwise returns the fallback
  English title compiled into `@u_extensions` / `@collation_extensions`.
  """
  @spec localized_title(atom(), String.t() | atom(), String.t()) :: String.t()
  def localized_title(key, ui_locale, fallback_title) do
    with cldr_key when not is_nil(cldr_key) <- Map.get(@field_to_cldr_key, key),
         keys when is_map(keys) <- load_keys(ui_locale),
         name when is_binary(name) <- Map.get(keys, cldr_key) do
      name
    else
      _ -> fallback_title
    end
  end

  defp load_keys(locale) do
    case Localize.Locale.get(locale, [:locale_display_names]) do
      {:ok, %{keys: keys}} -> keys
      _ -> nil
    end
  end

  @doc """
  Returns a list of valid `{value, label}` pairs for a given U-extension
  key. For most keys `value == label`; for `:tz` the label pairs the short
  UN/LOCODE-style code with the canonical IANA/Olson identifier.
  Returns `[]` when no validity data exists (free-form text field).
  """
  @spec u_extension_values(atom(), map()) :: [{String.t(), String.t()}]
  def u_extension_values(key, context \\ %{})
  def u_extension_values(:tz, _context), do: timezone_options()
  def u_extension_values(:sd, context), do: subdivision_options(Map.get(context, :territory))
  def u_extension_values(:nu, context), do: number_system_options(Map.get(context, :ui_locale))
  def u_extension_values(:ca, _context), do: calendar_options()
  def u_extension_values(:fw, context), do: first_day_options(Map.get(context, :ui_locale))
  def u_extension_values(:cu, _context), do: currency_options()
  def u_extension_values(:hc, context), do: hour_cycle_options(Map.get(context, :ui_locale))
  def u_extension_values(:rg, _context), do: region_override_options()
  def u_extension_values(:cf, context), do: currency_format_options(Map.get(context, :ui_locale))

  # Keys whose display labels read more naturally when capitalized.
  @capitalized_label_keys [:ms, :mu, :lb, :em, :lw, :ss]

  # Keys that map "true"/"false" to "yes"/"no" — render as "Yes (true)" / "No (false)".
  @boolean_keys [:kb, :kc, :kh, :kk, :kn]

  # Hand-polished labels for specific canonical/alias strings that don't
  # split cleanly on underscore/hyphen (e.g. "uksystem" → "UK System").
  @label_overrides %{
    "uksystem" => "UK System",
    "ussystem" => "US System"
  }

  def u_extension_values(key, _context) when is_atom(key) do
    data = Localize.SupplementalData.validity(:u)
    string_key = Atom.to_string(key)
    capitalize? = key in @capitalized_label_keys
    boolean? = key in @boolean_keys

    case Map.get(data, string_key) do
      %{} = map ->
        map
        |> Enum.map(fn {canonical, alias_name} ->
          label =
            cond do
              boolean? and is_binary(alias_name) ->
                "#{String.capitalize(alias_name)} (#{canonical})"

              true ->
                value_label(canonical, alias_name, capitalize?)
            end

          {canonical, label}
        end)
        |> Enum.sort_by(fn {canonical, _label} -> canonical end)

      _ ->
        []
    end
  end

  defp value_label(canonical, alias_name, capitalize?) when is_binary(alias_name) do
    "#{polish(canonical, capitalize?)} — #{polish(alias_name, capitalize?)}"
  end

  defp value_label(canonical, _, capitalize?), do: polish(canonical, capitalize?)

  defp polish(value, capitalize?) do
    case Map.get(@label_overrides, value) do
      nil -> maybe_capitalize(value, capitalize?)
      override -> override
    end
  end

  defp maybe_capitalize(value, false), do: value

  defp maybe_capitalize(value, true) do
    value |> String.split(~r/[_-]/) |> Enum.map_join(" ", &String.capitalize/1)
  end

  defp timezone_options do
    data = Localize.SupplementalData.validity(:u)

    (Map.get(data, "tz") || %{})
    |> Map.keys()
    |> Enum.map(&{&1, tz_label(&1)})
    |> Enum.sort_by(fn {_code, label} -> String.downcase(label) end)
  end

  defp tz_label(code) do
    case Localize.DateTime.Timezone.get_short_zone(code) do
      %{aliases: [iana | _]} -> "#{iana} (#{code})"
      _ -> code
    end
  end

  defp subdivision_options(nil), do: []
  defp subdivision_options(""), do: []

  defp subdivision_options(territory) when is_binary(territory) do
    case Localize.validate_territory(territory) do
      {:ok, territory} -> subdivision_options(territory)
      {:error, _exception} -> []
    end
  end

  defp subdivision_options(territory) when is_atom(territory) do
    case Localize.Territory.Subdivision.for_territory(territory) do
      {:ok, list} ->
        list
        |> Enum.map(&Atom.to_string/1)
        |> Enum.map(&{&1, subdivision_label(&1)})
        |> Enum.sort_by(fn {_code, label} -> String.downcase(label) end)

      _ ->
        []
    end
  end

  defp subdivision_options(_), do: []

  defp subdivision_label(code) do
    case Localize.Territory.Subdivision.display_name(code) do
      {:ok, name} -> "#{name} (#{code})"
      _ -> code
    end
  end

  @doc """
  Returns all available BCP-47 language subtags as strings, sorted.
  """
  @spec languages() :: [String.t()]
  def languages do
    case Localize.Language.languages_for() do
      {:ok, list} -> list |> Enum.map(&to_string/1) |> Enum.sort()
      _ -> []
    end
  end

  @doc """
  Returns all ISO-15924 script codes as strings, sorted.
  """
  @spec scripts() :: [String.t()]
  def scripts do
    case Localize.Script.scripts_for() do
      {:ok, list} -> list |> Enum.map(&to_string/1) |> Enum.sort()
      _ -> []
    end
  end

  @doc """
  Returns all ISO-3166 territory codes as strings, sorted.
  """
  @spec territories() :: [String.t()]
  def territories do
    Localize.Territory.individual_territories()
    |> Enum.map(&to_string/1)
    |> Enum.sort()
  end

  @doc """
  For the given language, returns `{scripts, territories}` that appear
  in actual CLDR locale identifiers. If the language is empty or
  unknown, returns `{[], []}`.
  """
  @spec scripts_and_territories_for_language(String.t() | nil) ::
          {[String.t()], [String.t()]}
  def scripts_and_territories_for_language(lang) when is_binary(lang) and lang != "" do
    prefix = lang <> "-"

    {scripts, territories} =
      Localize.all_locale_ids()
      |> Enum.reduce({MapSet.new(), MapSet.new()}, fn id, {sc, ter} ->
        s = Atom.to_string(id)

        cond do
          s == lang ->
            {sc, ter}

          String.starts_with?(s, prefix) ->
            parts = String.split(s, "-") |> tl()
            add_script_or_territory(parts, sc, ter)

          true ->
            {sc, ter}
        end
      end)

    {Enum.sort(MapSet.to_list(scripts)), Enum.sort(MapSet.to_list(territories))}
  end

  def scripts_and_territories_for_language(_), do: {[], []}

  # A script subtag is 4 letters; territory is 2 letters or 3 digits.
  defp add_script_or_territory([], sc, ter), do: {sc, ter}

  defp add_script_or_territory([part | rest], sc, ter) do
    cond do
      script?(part) ->
        add_script_or_territory(rest, MapSet.put(sc, part), ter)

      territory?(part) ->
        add_script_or_territory(rest, sc, MapSet.put(ter, part))

      true ->
        add_script_or_territory(rest, sc, ter)
    end
  end

  defp script?(s), do: String.length(s) == 4 and String.match?(s, ~r/^[A-Z][a-z]{3}$/)

  defp territory?(s) do
    (String.length(s) == 2 and String.match?(s, ~r/^[A-Z]{2}$/)) or
      (String.length(s) == 3 and String.match?(s, ~r/^\d{3}$/))
  end

  @doc """
  Assembles a BCP-47 locale string from the given parts and U-extension
  key/value map, then returns the canonical form via
  `Localize.validate_locale/1`.

  Returns `{:ok, canonical, %Localize.LanguageTag{}}` or `{:error, message}`.
  """
  @spec build(String.t(), String.t() | nil, String.t() | nil, %{optional(atom()) => String.t()}) ::
          {:ok, String.t(), Localize.LanguageTag.t(), String.t()} | {:error, String.t()}
  def build(language, script, territory, extensions) do
    raw = assemble_locale_string(language, script, territory, extensions)

    case Localize.validate_locale(raw) do
      {:ok, %Localize.LanguageTag{} = tag} ->
        canonical = Localize.LanguageTag.to_string(tag)
        {:ok, canonical, tag, raw}

      {:error, exception} when is_exception(exception) ->
        {:error, Exception.message(exception)}

      {:error, {_mod, message}} ->
        {:error, message}
    end
  end

  @doc """
  Produces the pre-canonical locale string from the given parts (useful
  to show users what they typed before the library normalizes it).
  """
  @spec assemble_locale_string(String.t(), String.t() | nil, String.t() | nil, map()) ::
          String.t()
  def assemble_locale_string(language, script, territory, extensions) do
    base =
      [language, script, territory]
      |> Enum.reject(&blank?/1)
      |> Enum.join("-")

    u_part =
      extensions
      |> Enum.reject(fn {_k, v} -> blank?(v) end)
      |> Enum.sort_by(fn {k, _} -> Atom.to_string(k) end)
      |> Enum.flat_map(fn {k, v} -> [Atom.to_string(k), String.downcase(to_string(v))] end)

    case u_part do
      [] -> base
      parts -> Enum.join([base, "u" | parts], "-")
    end
  end

  defp blank?(nil), do: true
  defp blank?(""), do: true
  defp blank?(_), do: false

  # Canonical CLDR display names for numbering systems (from ldml
  # localeDisplayNames/types where key="numbers"). Hardcoded because
  # Localize does not expose CLDR's numberingSystem display names as
  # a public API.
  @number_system_names %{
    "adlm" => "Adlam",
    "ahom" => "Ahom",
    "arab" => "Arabic-Indic",
    "arabext" => "Extended Arabic-Indic",
    "armn" => "Armenian",
    "armnlow" => "Armenian lowercase",
    "bali" => "Balinese",
    "beng" => "Bengali",
    "bhks" => "Bhaiksuki",
    "brah" => "Brahmi",
    "cakm" => "Chakma",
    "cham" => "Cham",
    "cyrl" => "Cyrillic",
    "deva" => "Devanagari",
    "diak" => "Dives Akuru",
    "ethi" => "Ethiopic",
    "finance" => "Financial",
    "fullwide" => "Full-width",
    "geor" => "Georgian",
    "gong" => "Gunjala Gondi",
    "gonm" => "Masaram Gondi",
    "grek" => "Greek",
    "greklow" => "Greek lowercase",
    "gujr" => "Gujarati",
    "guru" => "Gurmukhi",
    "hanidays" => "Chinese calendar day-of-month",
    "hanidec" => "Chinese decimal",
    "hans" => "Simplified Chinese",
    "hansfin" => "Simplified Chinese financial",
    "hant" => "Traditional Chinese",
    "hantfin" => "Traditional Chinese financial",
    "hebr" => "Hebrew",
    "hmng" => "Pahawh Hmong",
    "hmnp" => "Nyiakeng Puachue Hmong",
    "java" => "Javanese",
    "jpan" => "Japanese",
    "jpanfin" => "Japanese financial",
    "jpanyear" => "Japanese calendar year",
    "kali" => "Kayah Li",
    "kawi" => "Kawi",
    "khmr" => "Khmer",
    "knda" => "Kannada",
    "lana" => "Tai Tham Hora",
    "lanatham" => "Tai Tham Tham",
    "laoo" => "Lao",
    "latn" => "Latin",
    "lepc" => "Lepcha",
    "limb" => "Limbu",
    "mathbold" => "Mathematical bold",
    "mathdbl" => "Mathematical double-struck",
    "mathmono" => "Mathematical monospace",
    "mathsanb" => "Mathematical sans-serif bold",
    "mathsans" => "Mathematical sans-serif",
    "mlym" => "Malayalam",
    "modi" => "Modi",
    "mong" => "Mongolian",
    "mroo" => "Mro",
    "mtei" => "Meetei Mayek",
    "mymr" => "Myanmar",
    "mymrepka" => "Myanmar Eastern Pwo Karen",
    "mymrpao" => "Myanmar Pao",
    "mymrshan" => "Myanmar Shan",
    "mymrtlng" => "Myanmar Tai Laing",
    "nagm" => "Nag Mundari",
    "native" => "Native",
    "newa" => "Newa",
    "nkoo" => "N'Ko",
    "olck" => "Ol Chiki",
    "onao" => "Ol Onal",
    "orya" => "Oriya",
    "osma" => "Osmanya",
    "outlined" => "Outlined",
    "rohg" => "Hanifi Rohingya",
    "roman" => "Roman",
    "romanlow" => "Roman lowercase",
    "saur" => "Saurashtra",
    "shrd" => "Sharada",
    "sind" => "Khudawadi",
    "sinh" => "Sinhala Lith",
    "sora" => "Sora Sompeng",
    "sund" => "Sundanese",
    "takr" => "Takri",
    "talu" => "New Tai Lue",
    "taml" => "Tamil",
    "tamldec" => "Tamil decimal",
    "tangut" => "Tangut",
    "telu" => "Telugu",
    "thai" => "Thai",
    "tibt" => "Tibetan",
    "tirh" => "Tirhuta",
    "tnsa" => "Tai Nüa",
    "traditio" => "Traditional",
    "traditional" => "Traditional",
    "vaii" => "Vai",
    "wara" => "Warang Citi",
    "wcho" => "Wancho"
  }

  defp number_system_options(ui_locale) do
    types = types_for(ui_locale)
    data = Localize.SupplementalData.validity(:u)

    (Map.get(data, "nu") || %{})
    |> Map.keys()
    |> Enum.map(fn code -> {code, number_system_label(code, types)} end)
    |> Enum.sort_by(fn {_code, label} -> String.downcase(label) end)
  end

  defp number_system_label(code, types) do
    # Prefer CLDR's locale-translated name; fall back to the English
    # hardcoded map, then the raw code.
    name =
      type_name(types, :numbers, code) ||
        Map.get(@number_system_names, code) ||
        code

    "#{name} (#{code})"
  end

  defp calendar_options do
    data = Localize.SupplementalData.validity(:u)
    ca_map = Map.get(data, "ca") || %{}

    ca_map
    |> Enum.map(fn {canonical, alias_name} ->
      {canonical, calendar_label(canonical, alias_name)}
    end)
    |> Enum.sort_by(fn {_code, label} -> String.downcase(label) end)
  end

  defp calendar_label(canonical, alias_name) do
    name =
      lookup_calendar_name(canonical) || lookup_calendar_name(alias_name) || canonical

    # The API returns "Gregorian Calendar"; drop the word "Calendar"
    # anywhere in the string since the panel title already tells the
    # user what these are.
    short = name |> String.replace(~r/\s*\bCalendar\b\s*/, " ") |> String.trim()
    "#{short} (#{canonical})"
  end

  defp lookup_calendar_name(nil), do: nil

  # A deprecated BCP 47 code carries its replacement rather than a bare
  # alias — `islamicc` arrives as `{:deprecated, "islamic_civil"}`. Look
  # the replacement up so the picker still shows a real name.
  defp lookup_calendar_name({:deprecated, name}), do: lookup_calendar_name(name)

  defp lookup_calendar_name(name) when is_binary(name) do
    case calendar_display_name(name) do
      {:ok, display} -> display
      _other -> nil
    end
  end

  # The validity data is CLDR-derived and its value shapes can grow. Fall
  # back to the raw code rather than taking down the page.
  defp lookup_calendar_name(_other), do: nil

  defp calendar_display_name(name) do
    with {:ok, calendar_type} <- Params.known_atom(name, Localize.Calendar.known_calendars()) do
      Localize.Calendar.display_name(:calendar, calendar_type)
    end
  end

  @day_names %{
    "sun" => "Sunday",
    "mon" => "Monday",
    "tue" => "Tuesday",
    "wed" => "Wednesday",
    "thu" => "Thursday",
    "fri" => "Friday",
    "sat" => "Saturday"
  }

  @day_order %{"mon" => 1, "tue" => 2, "wed" => 3, "thu" => 4, "fri" => 5, "sat" => 6, "sun" => 7}

  @hour_cycle_names %{
    "h11" => "12-hour (0–11)",
    "h12" => "12-hour (1–12)",
    "h23" => "24-hour (0–23)",
    "h24" => "24-hour (1–24)"
  }

  @currency_format_names %{
    "standard" => "Standard",
    "account" => "Accounting"
  }

  defp currency_format_options(ui_locale) do
    types = types_for(ui_locale)
    data = Localize.SupplementalData.validity(:u)
    cf_map = Map.get(data, "cf") || %{}

    cf_map
    |> Map.keys()
    |> Enum.map(fn code ->
      name =
        type_name(types, :cf, code) ||
          Map.get(@currency_format_names, code) || code

      {code, "#{name} (#{code})"}
    end)
    |> Enum.sort_by(fn {_code, label} -> label end)
  end

  defp region_override_options do
    Localize.Territory.individual_territories()
    |> Enum.map(fn atom ->
      code = atom |> Atom.to_string() |> String.downcase()

      name =
        case Localize.Territory.display_name(atom) do
          {:ok, display} -> display
          _ -> Atom.to_string(atom)
        end

      # CLDR encodes -u-rg values as "<lowercase-region>zzzz"
      {"#{code}zzzz", "#{name} (#{String.upcase(code)})"}
    end)
    |> Enum.sort_by(fn {_v, label} -> String.downcase(label) end)
  end

  defp hour_cycle_options(ui_locale) do
    types = types_for(ui_locale)
    data = Localize.SupplementalData.validity(:u)
    hc_map = Map.get(data, "hc") || %{}

    hc_map
    |> Map.keys()
    |> Enum.map(fn code ->
      name =
        type_name(types, :hc, code) ||
          Map.get(@hour_cycle_names, code) || code

      {code, "#{name} (#{code})"}
    end)
    |> Enum.sort_by(fn {code, _} -> code end)
  end

  defp currency_options do
    data = Localize.SupplementalData.validity(:u)
    cu_map = Map.get(data, "cu") || %{}

    cu_map
    |> Map.keys()
    |> Enum.map(fn code -> {code, currency_label(code)} end)
    |> Enum.sort_by(fn {_code, label} -> String.downcase(label) end)
  end

  defp currency_label(code) do
    case Localize.Currency.display_name(String.upcase(code)) do
      {:ok, name} -> "#{name} (#{code})"
      _ -> code
    end
  end

  @day_name_numeric %{
    "mon" => 1,
    "tue" => 2,
    "wed" => 3,
    "thu" => 4,
    "fri" => 5,
    "sat" => 6,
    "sun" => 7
  }

  defp first_day_options(ui_locale) do
    data = Localize.SupplementalData.validity(:u)
    fw_map = Map.get(data, "fw") || %{}
    cldr_days = localized_weekday_names(ui_locale)

    fw_map
    |> Map.keys()
    |> Enum.map(fn code ->
      name =
        Map.get(cldr_days, code) || Map.get(@day_names, code) || code

      {code, "#{name} (#{code})"}
    end)
    |> Enum.sort_by(fn {code, _} -> Map.get(@day_order, code, 99) end)
  end

  # CLDR's calendar data exposes wide-form weekday names per locale
  # via `Localize.Calendar.display_name(:day_of_week, N, locale: ui_locale)`.
  # N is the ISO day number (1 = Monday … 7 = Sunday).
  defp localized_weekday_names(nil), do: %{}

  defp localized_weekday_names(ui_locale) do
    Enum.reduce(@day_name_numeric, %{}, fn {code, iso_day}, acc ->
      case Localize.Calendar.display_name(:day_of_week, iso_day, locale: ui_locale) do
        {:ok, name} -> Map.put(acc, code, String.capitalize(name))
        _ -> acc
      end
    end)
  end

  # Pulls the `locale_display_names.types` map for the given UI locale,
  # or `nil` when loading fails. Callers use this to look up CLDR-
  # translated names for number systems, hour cycles, currency formats,
  # calendars, and so on.
  defp types_for(nil), do: nil

  defp types_for(ui_locale) do
    case Localize.Locale.get(ui_locale, [:locale_display_names]) do
      {:ok, %{types: types}} -> types
      _ -> nil
    end
  end

  # The CLDR-translated name of a BCP 47 type code, such as a number
  # system or an hour cycle, from the `types` map `types_for/1` loads.
  # The code is matched against the map's keys rather than converted to
  # an atom.
  defp type_name(nil, _category, _code) do
    nil
  end

  defp type_name(types, category, code) do
    types
    |> Map.get(category, %{})
    |> Enum.find_value(fn {key, name} ->
      if to_string(key) == code do
        name
      end
    end)
  end
end
