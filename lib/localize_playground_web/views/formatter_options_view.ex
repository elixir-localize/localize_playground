defmodule LocalizePlaygroundWeb.FormatterOptionsView do
  @moduledoc """
  Reads the `:formatter_options` controls of the Money input page from
  its URL parameters.

  Each option of `Money.Input.FormatterOptions` is one control, sent as
  the parameter `fo_<option>` (`fo_select_on_focus=true`), the names
  the retired money playground used, so its links keep their options.
  A blank control leaves the option out.

  A value the form can send but the library refuses (a letter as the
  decimal alternative, a negative step) is passed on as typed, so the
  page shows what `Money.Input.FormatterOptions.validate/1` says about
  it. Nothing here makes an atom from a parameter: each choice is
  matched against the atoms the control offers.

  The public functions are `controls/0`, `from_params/1`, `query/1`
  and `heex_attribute/1`.

  """

  @param_prefix "fo_"

  # Text controls are cut to this length, enough for any step or
  # character a caller would write.
  @max_text_length 200

  # Steps whose exponent is in this range are written out in full.
  @normal_exponents -40..40

  @controls [
    {:decimal_character_alternative, :character},
    {:allow_decimal_padding, :padding},
    {:always_allow_decimal_character, :boolean},
    {:caret_position_on_focus, {:enum, [:start, :end, :decimal_left, :decimal_right]}},
    {:select_on_focus, :boolean},
    {:select_number_only, :boolean},
    {:modify_value_on_wheel, :boolean},
    {:wheel_step, :step},
    {:modify_value_on_up_down_arrow, :boolean},
    {:up_down_step, :step},
    {:empty_input_behavior, {:enum, [:focus, :press, :always, :zero, :null]}},
    {:leading_zero, {:enum, [:allow, :deny, :keep]}},
    {:on_invalid_paste, {:enum, [:error, :ignore, :clamp, :truncate, :replace]}},
    {:show_only_numbers_on_focus, :boolean},
    {:show_warnings, :boolean}
  ]

  @typedoc """
  The kind of value a control takes: a choice of `true` or `false`, a
  choice among atoms, the decimal padding choices, a character as
  typed, or a step as typed.
  """
  @type kind :: :boolean | {:enum, [atom()]} | :padding | :character | :step

  @doc """
  Returns the controls in the order the form shows them.

  ### Returns

  * A list of `{option, kind}` tuples, where `option` is the
    `Money.Input.FormatterOptions` option name and `kind` is a
    `t:kind/0`.

  ### Example

      iex> LocalizePlaygroundWeb.FormatterOptionsView.controls()
      ...> |> List.first()
      {:decimal_character_alternative, :character}

  """
  @spec controls() :: [{atom(), kind()}]
  def controls do
    @controls
  end

  @doc """
  Returns the formatter options the parameters name.

  ### Arguments

  * `params` is the map of request or event parameters.

  ### Returns

  * A keyword list of options in the order of `controls/0`. A blank,
    unknown or non-string parameter leaves its option out.

  ### Examples

      iex> LocalizePlaygroundWeb.FormatterOptionsView.from_params(%{
      ...>   "fo_select_on_focus" => "true",
      ...>   "fo_wheel_step" => "0.5",
      ...>   "fo_leading_zero" => "bogus"
      ...> })
      [select_on_focus: true, wheel_step: Decimal.new("0.5")]

      iex> LocalizePlaygroundWeb.FormatterOptionsView.from_params(%{
      ...>   "fo_decimal_character_alternative" => "none",
      ...>   "fo_allow_decimal_padding" => "floats"
      ...> })
      [decimal_character_alternative: nil, allow_decimal_padding: :floats]

  """
  @spec from_params(map()) :: Keyword.t()
  def from_params(params) when is_map(params) do
    Enum.flat_map(@controls, fn {option, kind} ->
      parse_control(option, kind, text_param(params, option))
    end)
  end

  @doc """
  Returns the formatter option parameters to keep in the page URL.

  ### Arguments

  * `params` is the map of event parameters the form sent.

  ### Returns

  * A map from each `fo_` parameter name to its text, for the
    controls that are not blank. Text is kept as typed, cut to 200
    characters, so a value the library refuses stays in the URL to be
    shown.

  ### Example

      iex> LocalizePlaygroundWeb.FormatterOptionsView.query(%{
      ...>   "fo_select_on_focus" => "true",
      ...>   "fo_leading_zero" => "",
      ...>   "locale" => "de"
      ...> })
      %{"fo_select_on_focus" => "true"}

  """
  @spec query(map()) :: %{String.t() => String.t()}
  def query(params) when is_map(params) do
    for {option, _kind} <- @controls,
        text = text_param(params, option),
        not is_nil(text),
        into: %{} do
      {@param_prefix <> Atom.to_string(option), text}
    end
  end

  @doc """
  Returns the `formatter_options={...}` attribute a caller would write
  for `options`.

  ### Arguments

  * `options` is a keyword list as `from_params/1` returns it.

  ### Returns

  * The attribute as a line of HEEx, indented two spaces, or

  * `nil` when there are no options.

  ### Examples

      iex> LocalizePlaygroundWeb.FormatterOptionsView.heex_attribute([])
      nil

      iex> LocalizePlaygroundWeb.FormatterOptionsView.heex_attribute(
      ...>   select_on_focus: true,
      ...>   wheel_step: Decimal.new("0.5")
      ...> )
      "  formatter_options={[select_on_focus: true, wheel_step: 0.5]}"

  """
  @spec heex_attribute(Keyword.t()) :: String.t() | nil
  def heex_attribute([]) do
    nil
  end

  def heex_attribute([_ | _] = options) do
    entries =
      Enum.map_join(options, ", ", fn {option, value} -> "#{option}: #{literal(value)}" end)

    "  formatter_options={[#{entries}]}"
  end

  # A step is written as the number a caller would type, unless its
  # exponent is so large that the digits would not fit on a page
  # (`1e999999999` written out is a billion digits).
  defp literal(%Decimal{exp: exponent} = value) when exponent in @normal_exponents do
    Decimal.to_string(value, :normal)
  end

  defp literal(%Decimal{} = value) do
    Decimal.to_string(value, :scientific)
  end

  defp literal(value) do
    inspect(value)
  end

  defp text_param(params, option) do
    case Map.fetch(params, @param_prefix <> Atom.to_string(option)) do
      {:ok, text} when is_binary(text) and text != "" -> String.slice(text, 0, @max_text_length)
      _absent_or_not_text -> nil
    end
  end

  defp parse_control(_option, _kind, nil) do
    []
  end

  defp parse_control(option, :boolean, "true") do
    [{option, true}]
  end

  defp parse_control(option, :boolean, "false") do
    [{option, false}]
  end

  defp parse_control(option, {:enum, values}, text) do
    case Enum.find(values, &(Atom.to_string(&1) == text)) do
      nil -> []
      value -> [{option, value}]
    end
  end

  defp parse_control(option, :padding, "true") do
    [{option, true}]
  end

  defp parse_control(option, :padding, "false") do
    [{option, false}]
  end

  defp parse_control(option, :padding, "floats") do
    [{option, :floats}]
  end

  defp parse_control(option, :padding, text) do
    [{option, integer_or_text(text)}]
  end

  defp parse_control(option, :character, "none") do
    [{option, nil}]
  end

  defp parse_control(option, :character, text) do
    [{option, text}]
  end

  defp parse_control(option, :step, "progressive") do
    [{option, :progressive}]
  end

  defp parse_control(option, :step, text) do
    case Decimal.parse(text) do
      {decimal, ""} -> [{option, decimal}]
      _not_a_number -> [{option, text}]
    end
  end

  defp parse_control(_option, _kind, _text) do
    []
  end

  defp integer_or_text(text) do
    case Integer.parse(text) do
      {integer, ""} -> integer
      _not_an_integer -> text
    end
  end
end
