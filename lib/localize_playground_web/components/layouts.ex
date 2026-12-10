defmodule LocalizePlaygroundWeb.Layouts do
  use LocalizePlaygroundWeb, :html

  embed_templates("layouts/*")

  # The live actions of the pages in the Inputs section, which all
  # light the one Inputs tab. The plain-form page is controller
  # rendered and assigns `:inputs_form` itself.
  @inputs_actions [
    :inputs_number,
    :inputs_number_parse,
    :inputs_number_format,
    :inputs_number_locale,
    :inputs_date,
    :inputs_date_range,
    :inputs_date_range_picker,
    :inputs_date_live,
    :inputs_money,
    :inputs_money_parse,
    :inputs_money_format,
    :inputs_money_locale,
    :inputs_unit,
    :inputs_form
  ]

  def tab_href(nil, path), do: path
  def tab_href("", path), do: path

  def tab_href(locale, path) when is_binary(locale) do
    if locale == "en", do: path, else: path <> "?locale=" <> URI.encode_www_form(locale)
  end

  def tab_href(_, path), do: path

  @doc """
  Returns whether a live action belongs to the Inputs section.

  ### Arguments

  * `live_action` is the page's live action.

  ### Returns

  * `true` for a page of the Inputs section, or

  * `false` otherwise.

  """
  @spec inputs_page?(atom()) :: boolean()
  def inputs_page?(live_action) do
    live_action in @inputs_actions
  end
end
