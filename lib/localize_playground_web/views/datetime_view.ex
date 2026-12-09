defmodule LocalizePlaygroundWeb.DateTimeView do
  @moduledoc """
  Pure helpers for the Dates & Times, Intervals, and Durations tabs.
  Wraps Localize.Date / Time / DateTime / Interval / Duration and
  provides skeleton resolution, pattern tokenization, and calendar
  introspection for the UI.
  """

  alias Localize.DateTime.Format
  alias Localize.DateTime.Format.{Match, Compiler}

  @standard_styles [:short, :medium, :long, :full]
  @duration_formats [:long, :short, :narrow]

  @interval_formats [:short, :medium, :long, :full]
  @interval_fields [:date, :month, :month_and_day, :year_and_month]

  @calendar_options [
    {Calendar.ISO, "Gregorian"},
    {Calendrical.Buddhist, "Buddhist"},
    {Calendrical.Chinese, "Chinese"},
    {Calendrical.Coptic, "Coptic"},
    {Calendrical.Korean, "Dangi"},
    {Calendrical.Ethiopic, "Ethiopic"},
    {Calendrical.Ethiopic.AmeteAlem, "Ethiopic Amete Alem"},
    {Calendrical.Hebrew, "Hebrew"},
    {Calendrical.Indian, "Indian National"},
    {Calendrical.Islamic.Observational, "Hijri"},
    {Calendrical.Islamic.Civil, "Hijri (civil)"},
    {Calendrical.Islamic.Tbla, "Hijri (tabular, astronomical)"},
    {Calendrical.Islamic.Rgsa, "Hijri (Saudi Arabia, sighting)"},
    {Calendrical.Islamic.UmmAlQura, "Hijri (Umm al-Qura)"},
    {Calendrical.Japanese, "Japanese"},
    {Calendrical.Persian, "Persian"},
    {Calendrical.Roc, "Minguo (ROC)"}
  ]

  @doc "Four standard style atoms — ordered from compact to verbose."
  def standard_styles, do: @standard_styles

  @doc "Duration `:format` atoms — the display width of each unit."
  def duration_formats, do: @duration_formats

  @doc "Interval `:format` atoms — how wide the selected fields render."
  def interval_formats, do: @interval_formats

  @doc "Interval `:fields` atoms — which date fields appear."
  def interval_fields, do: @interval_fields

  @doc """
  The calendars the Dates & Times and Calendars tabs offer, as
  `{calendar_module, label}` pairs. A calendar is always a module;
  the CLDR calendar type that names its months and days is derived
  from the module with `cldr_calendar_type/1`.
  """
  @spec calendar_options() :: [{module(), String.t()}]
  def calendar_options, do: @calendar_options

  @doc """
  Resolves a calendar picked in a form, the `inspect/1` form of one of
  the modules in `calendar_options/0`, to that module. Never creates an
  atom.

  Returns `{:ok, calendar_module}`, or `:error` for anything else.
  """
  @spec calendar_from_param(String.t()) :: {:ok, module()} | :error
  def calendar_from_param(value) when is_binary(value) do
    case Enum.find(@calendar_options, fn {calendar, _label} -> inspect(calendar) == value end) do
      {calendar, _label} -> {:ok, calendar}
      nil -> :error
    end
  end

  def calendar_from_param(_value) do
    :error
  end

  @doc """
  Returns the CLDR calendar type of a calendar module, the key CLDR's
  calendar data is looked up by: `:gregorian` for `Calendar.ISO`.
  """
  @spec cldr_calendar_type(module()) :: atom()
  def cldr_calendar_type(Calendar.ISO) do
    :gregorian
  end

  def cldr_calendar_type(calendar) do
    calendar.cldr_calendar_type()
  end

  @doc """
  Converts a date, naive date-time or date-time into a calendar
  module, so it formats in that calendar. A `Time` has no calendar
  fields and is returned unchanged.

  Returns `{:ok, converted}` or `{:error, message}`.
  """
  @spec convert_calendar(Date.t() | NaiveDateTime.t() | DateTime.t() | Time.t(), module()) ::
          {:ok, Date.t() | NaiveDateTime.t() | DateTime.t() | Time.t()} | {:error, String.t()}
  def convert_calendar(%Date{} = date, calendar) do
    converted(Date.convert(date, calendar), calendar)
  end

  def convert_calendar(%NaiveDateTime{} = datetime, calendar) do
    converted(NaiveDateTime.convert(datetime, calendar), calendar)
  end

  def convert_calendar(%DateTime{} = datetime, calendar) do
    converted(DateTime.convert(datetime, calendar), calendar)
  end

  def convert_calendar(%Time{} = time, _calendar) do
    {:ok, time}
  end

  defp converted({:ok, value}, _calendar) do
    {:ok, value}
  end

  defp converted({:error, _reason}, calendar) do
    {:error, "Cannot convert to #{inspect(calendar)}"}
  end

  @doc """
  Returns the list of available CLDR skeleton atoms for a locale and
  calendar type. Used to populate a `<datalist>` autocomplete.
  """
  @spec available_skeletons(atom() | String.t(), atom()) :: [atom()]
  def available_skeletons(locale, calendar_type \\ :gregorian) do
    try do
      with {:ok, _tag} <- Localize.validate_locale(locale),
           {:ok, formats} <- Format.available_formats(locale, calendar_type) do
        formats |> Map.keys() |> Enum.sort_by(&Atom.to_string/1)
      else
        _ -> []
      end
    rescue
      _ -> []
    end
  end

  @doc """
  Given a skeleton, as an atom or as text, and a locale, returns
  `%{requested:, resolved:, pattern:}`. Text is matched as it stands
  and never converted to an atom, so a skeleton typed by a user
  cannot grow the atom table. The `resolved` skeleton may differ from the
  requested one when CLDR's best-match algorithm picks a close
  alternative. `pattern` is the CLDR pattern string the resolved
  skeleton produces.
  """
  @spec resolve_skeleton(atom() | String.t(), atom() | String.t(), atom()) :: map()
  def resolve_skeleton(skeleton, locale, calendar_type \\ :gregorian)
      when is_atom(skeleton) or is_binary(skeleton) do
    try do
      with {:ok, _tag} <- Localize.validate_locale(locale),
           {:ok, resolved} <- Match.best_match(skeleton, locale, calendar_type),
           {:ok, formats} <- Format.available_formats(locale, calendar_type) do
        case resolved do
          {date_skel, time_skel} ->
            %{
              requested: skeleton,
              resolved: resolved,
              pattern: {Map.get(formats, date_skel), Map.get(formats, time_skel)}
            }

          atom when is_atom(atom) ->
            %{requested: skeleton, resolved: resolved, pattern: Map.get(formats, resolved)}
        end
      else
        {:error, exception} when is_exception(exception) -> %{error: Exception.message(exception)}
        {:error, message} when is_binary(message) -> %{error: message}
        _ -> %{error: "No match for #{inspect(skeleton)} in #{inspect(locale)}."}
      end
    rescue
      exception -> %{error: Exception.message(exception)}
    end
  end

  @doc """
  Tokenises a CLDR date/time pattern into a list of
  `{type, count_or_literal}` pairs for display.
  """
  @spec tokenize_pattern(String.t()) :: {:ok, [tuple()]} | {:error, String.t()}
  def tokenize_pattern(pattern) when is_binary(pattern) do
    case Compiler.tokenize(pattern) do
      {:ok, tokens, _end_line} ->
        simplified =
          Enum.map(tokens, fn
            {type, _line, count_or_literal} -> {type, count_or_literal}
          end)

        {:ok, simplified}

      {:error, {_line, _module, message}} ->
        {:error, IO.iodata_to_binary(message)}

      {:error, message} when is_binary(message) ->
        {:error, message}
    end
  end

  @doc """
  Runs Localize.Date.to_string with the given options, returning
  `{:ok, string}` or `{:error, message}`. The date formats in its own
  calendar; convert it first with `convert_calendar/2`.
  """
  def format_date(%Date{} = date, options) do
    safe(fn -> Localize.Date.to_string(date, options) end)
  end

  def format_time(%Time{} = time, options) do
    safe(fn -> Localize.Time.to_string(time, options) end)
  end

  def format_datetime(%NaiveDateTime{} = datetime, options) do
    safe(fn -> Localize.DateTime.to_string(datetime, options) end)
  end

  def format_datetime(%DateTime{} = datetime, options) do
    safe(fn -> Localize.DateTime.to_string(datetime, options) end)
  end

  def format_interval(from, to, options) do
    safe(fn -> Localize.Interval.to_string(from, to, options) end)
  end

  def format_duration(%Localize.Duration{} = duration, options) do
    safe(fn -> Localize.Duration.to_string(duration, options) end)
  end

  def format_duration_time(%Localize.Duration{} = duration, pattern) when is_binary(pattern) do
    safe(fn -> Localize.Duration.to_time_string(duration, format: pattern) end)
  end

  # Localize sometimes raises (rather than returning {:error, _}) when
  # the locale data isn't loaded or the format combination is unsupported.
  # Catch those so the LiveView can show a clean error card.
  defp safe(fun) do
    fun.() |> normalize_result()
  rescue
    exception -> {:error, Exception.message(exception)}
  end

  @doc "Construct a Localize.Duration from two date-likes."
  def duration_between(from, to), do: Localize.Duration.new(from, to)

  defp normalize_result({:ok, string}), do: {:ok, string}

  defp normalize_result({:error, exception}) when is_exception(exception),
    do: {:error, Exception.message(exception)}

  defp normalize_result({:error, {_mod, message}}), do: {:error, message}
  defp normalize_result({:error, message}) when is_binary(message), do: {:error, message}
  defp normalize_result(other), do: {:error, inspect(other)}
end
