defmodule LocalizePlaygroundWeb.RedirectController do
  @moduledoc """
  Redirects a path that has moved to the page that replaced it.

  The router gives each redirecting route its target in the route's
  assigns (`assigns: %{to: "/inputs/number"}`). The request's query
  string is carried over unchanged, so a shared link keeps its state.

  """

  use Phoenix.Controller, formats: [:html]

  @doc """
  Redirects to the target path the route assigns, keeping the
  request's query string.

  ### Arguments

  * `conn` is the `Plug.Conn` for the request. Its assigns carry
    `:to`, the path to redirect to.

  * `params` are the request parameters, which are not used: the
    query string is carried over as it was sent.

  ### Returns

  * The `Plug.Conn` with a 302 redirect to the target path.

  """
  @spec show(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def show(%Plug.Conn{assigns: %{to: to}, query_string: query_string} = conn, _params) do
    redirect(conn, to: with_query(to, query_string))
  end

  defp with_query(path, "") do
    path
  end

  defp with_query(path, query_string) do
    path <> "?" <> query_string
  end
end
