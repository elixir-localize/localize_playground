defmodule LocalizePlaygroundWeb.FormatterOptionsViewTest do
  use ExUnit.Case, async: true

  alias LocalizePlaygroundWeb.FormatterOptionsView

  doctest FormatterOptionsView

  describe "from_params/1" do
    test "reads every kind of control" do
      params = %{
        "fo_decimal_character_alternative" => ";",
        "fo_allow_decimal_padding" => "3",
        "fo_always_allow_decimal_character" => "false",
        "fo_caret_position_on_focus" => "decimal_left",
        "fo_up_down_step" => "progressive",
        "fo_on_invalid_paste" => "truncate"
      }

      assert FormatterOptionsView.from_params(params) == [
               decimal_character_alternative: ";",
               allow_decimal_padding: 3,
               always_allow_decimal_character: false,
               caret_position_on_focus: :decimal_left,
               up_down_step: :progressive,
               on_invalid_paste: :truncate
             ]
    end

    test "passes text the library will refuse on as typed" do
      params = %{
        "fo_decimal_character_alternative" => "x",
        "fo_allow_decimal_padding" => "lots",
        "fo_wheel_step" => "-1",
        "fo_up_down_step" => "a lot"
      }

      assert FormatterOptionsView.from_params(params) == [
               decimal_character_alternative: "x",
               allow_decimal_padding: "lots",
               wheel_step: Decimal.new("-1"),
               up_down_step: "a lot"
             ]
    end

    test "leaves out blank, unknown and non-string values" do
      params = %{
        "fo_select_on_focus" => "",
        "fo_show_warnings" => "yes",
        "fo_leading_zero" => "Allow",
        "fo_empty_input_behavior" => ["zero"],
        "fo_wheel_step" => %{"a" => "1"},
        "fo_unknown_option" => "true",
        "select_on_focus" => "true"
      }

      assert FormatterOptionsView.from_params(params) == []
    end

    test "cuts over-long text" do
      [wheel_step: text] =
        FormatterOptionsView.from_params(%{"fo_wheel_step" => String.duplicate("x", 5_000)})

      assert String.length(text) == 200
    end
  end

  describe "heex_attribute/1" do
    test "writes a step with a large exponent in scientific form" do
      options =
        FormatterOptionsView.from_params(%{"fo_wheel_step" => "1e50", "fo_up_down_step" => "1e5"})

      assert FormatterOptionsView.heex_attribute(options) ==
               "  formatter_options={[wheel_step: 1E+50, up_down_step: 100000]}"
    end

    test "writes text the library will refuse as a string" do
      assert FormatterOptionsView.heex_attribute(decimal_character_alternative: "x\"y") ==
               ~S|  formatter_options={[decimal_character_alternative: "x\"y"]}|
    end
  end
end
