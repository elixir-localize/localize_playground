defmodule LocalizePlaygroundWeb.RedirectController do
  @moduledoc """
  Redirects a path that has moved to the page that replaced it.

  The router gives each redirecting route its target in the route's
  assigns (`assigns: %{to: "/inputs/number"}`). The request's query
  string is carried over unchanged, so a shared link keeps its state.

  A route whose old page showed different tables by its `mode`
  parameter also assigns `:modes`, a map from a `mode` value to the
  path for it (`modes: %{"money" => "/inputs/money/parse"}`); `:to` is
  the target for any other value and for none.

  """

  use Phoenix.Controller, formats: [:html]

  @doc """
  Redirects to the target path the route assigns, keeping the
  request's query string.

  ### Arguments

  * `conn` is the `Plug.Conn` for the request. Its assigns carry
    `:to`, the path to redirect to, and optionally `:modes`, a map
    from a `mode` parameter value to the path for it.

  * `params` are the request parameters. Only `mode` is read, and only
    when the route assigns `:modes`; the query string is carried over
    as it was sent.

  ### Returns

  * The `Plug.Conn` with a 302 redirect to the target path.

  """
  @spec show(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def show(%Plug.Conn{assigns: %{to: to}, query_string: query_string} = conn, params) do
    path = target(to, Map.get(conn.assigns, :modes, %{}), Map.get(params, "mode"))
    redirect(conn, to: with_query(path, query_string))
  end

  # A forged `mode` (a list, a map, an unknown value) falls through to
  # the default target.
  defp target(to, modes, mode) when is_binary(mode) do
    Map.get(modes, mode, to)
  end

  defp target(to, _modes, _mode) do
    to
  end

  defp with_query(path, "") do
    path
  end

  defp with_query(path, query_string) do
    path <> "?" <> query_string
  end
end
