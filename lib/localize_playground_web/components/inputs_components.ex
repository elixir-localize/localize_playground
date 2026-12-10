defmodule LocalizePlaygroundWeb.InputsComponents do
  @moduledoc """
  Components shared by the pages of the Inputs section.

  The section has one page per input family, and a plain-form page
  with one input of each. `inputs_nav/1` renders
  the sub-navigation between them, below the app's tabs, and
  `parse_result/1` and `validation_result/1` show what the server
  makes of a submitted field.

  """

  use LocalizePlaygroundWeb, :html

  import LocalizePlaygroundWeb.Layouts, only: [tab_href: 2]

  attr(:current, :atom, required: true, doc: "The family of the page being shown.")
  attr(:page, :atom, default: :input, doc: "The page of the family being shown.")
  attr(:locale, :string, default: nil, doc: "The locale each link carries.")

  @doc """
  Renders the sub-navigation between the Inputs section's families,
  and between the pages of the current family when it has more than
  one.

  ### Arguments

  * `assigns` holds `:current`, the family of the page being shown
    (`:number`, `:date`, `:money` or `:unit`, or `:form` for the
    plain-form page), `:page`, the page of that family (`:input` by
    default; `:parse`, `:format` and `:locale` for numbers and money,
    `:range`, `:range_picker` and `:live` for dates), and `:locale`,
    the locale each link carries as its `locale` parameter.

  ### Returns

  * The rendered navigation.

  """
  def inputs_nav(assigns) do
    assigns =
      assigns
      |> assign(:families, families())
      |> assign(:pages, family_pages(assigns.current))

    ~H"""
    <nav class="lp-subtabs" aria-label={~t"Input families"}>
      <a
        :for={{family, label, path} <- @families}
        class={[@current == family && "active"]}
        aria-current={@current == family && "page"}
        href={tab_href(@locale, path)}
      >
        {label}
      </a>
    </nav>
    <nav :if={match?([_, _ | _], @pages)} class="lp-subtabs lp-subtabs-pages" aria-label={~t"Pages"}>
      <a
        :for={{page, label, path} <- @pages}
        class={[@page == page && "active"]}
        aria-current={@page == page && "page"}
        href={tab_href(@locale, path)}
      >
        {label}
      </a>
    </nav>
    """
  end

  attr(:result, :any, required: true, doc: "A parser's `{:ok, value}` or `{:error, exception}`.")

  @doc """
  Renders a parser's result as code, marked when parsing failed.

  ### Arguments

  * `assigns` holds `:result`, the `{:ok, value}` or
    `{:error, exception}` a parser returned.

  ### Returns

  * The rendered result.

  """
  def parse_result(assigns) do
    ~H"""
    <code class={["lp-input-parsed", parse_failed?(@result) && "lp-input-failed"]}>{parsed_text(@result)}</code>
    """
  end

  attr(:validation, :any,
    required: true,
    doc: "A validator's `:ok` or `{:error, exception}`, or `:not_parsed`."
  )

  @doc """
  Renders a validator's result: its errors as a list, or the result
  as code.

  ### Arguments

  * `assigns` holds `:validation`, the `:ok` or
    `{:error, exception}` a validator returned, or `:not_parsed`
    when the text did not parse and so was not validated.

  ### Returns

  * The rendered result.

  """
  def validation_result(assigns) do
    assigns = assign(assigns, :errors, validation_errors(assigns.validation))

    ~H"""
    <ul :if={match?([_ | _], @errors)} class="lp-input-errors">
      <li :for={{kind, message} <- @errors}><code>{inspect(kind)}</code> {message}</li>
    </ul>
    <code :if={not match?([_ | _], @errors)}>{validation_text(@validation)}</code>
    """
  end

  defp families do
    [
      {:number, ~t"Number", "/inputs/number"},
      {:date, ~t"Date", "/inputs/date"},
      {:money, ~t"Money", "/inputs/money"},
      {:unit, ~t"Unit", "/inputs/unit"},
      {:form, ~t"Plain form", "/inputs/form"}
    ]
  end

  defp family_pages(:number) do
    [
      {:input, ~t"Input", "/inputs/number"},
      {:parse, ~t"Parse", "/inputs/number/parse"},
      {:format, ~t"Format", "/inputs/number/format"},
      {:locale, ~t"Locale", "/inputs/number/locale"}
    ]
  end

  defp family_pages(:date) do
    [
      {:input, ~t"Input", "/inputs/date"},
      {:range, ~t"Range", "/inputs/date/range"},
      {:range_picker, ~t"Range picker", "/inputs/date/range-picker"},
      {:live, ~t"Server-rendered grid", "/inputs/date/live"}
    ]
  end

  defp family_pages(:money) do
    [
      {:input, ~t"Input", "/inputs/money"},
      {:parse, ~t"Parse", "/inputs/money/parse"},
      {:format, ~t"Format", "/inputs/money/format"},
      {:locale, ~t"Locale", "/inputs/money/locale"}
    ]
  end

  defp family_pages(_family) do
    []
  end

  defp parsed_text({:ok, value}) do
    "{:ok, #{inspect(value)}}"
  end

  defp parsed_text({:error, exception}) do
    "{:error, #{inspect(exception.__struct__)}} — #{Exception.message(exception)}"
  end

  defp parse_failed?({:error, _exception}) do
    true
  end

  defp parse_failed?(_result) do
    false
  end

  defp validation_errors({:error, %Localize.Inputs.ValidationError{errors: errors}}) do
    errors
  end

  defp validation_errors(_validation) do
    []
  end

  defp validation_text(:ok) do
    ":ok"
  end

  defp validation_text(:not_parsed) do
    "— (not validated: the text did not parse)"
  end

  defp validation_text({:error, exception}) do
    Exception.message(exception)
  end
end
