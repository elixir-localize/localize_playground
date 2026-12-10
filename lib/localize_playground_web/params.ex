defmodule LocalizePlaygroundWeb.Params do
  @moduledoc """
  Reads option params from a LiveView event.

  A select or radio group sends its value as text, and the client can
  send any text it likes. Each value is matched against the atoms the
  page offers for that option, so no atom is made from a param and a
  value the page never offered is ignored rather than raising.

  The primary API is `known_atom/2`, which matches one value, and
  `assign_known_atoms/3`, which assigns every option a page offers
  from an event's params.

  """

  import Phoenix.Component, only: [assign: 3]

  @doc """
  Returns the atom among `allowed` whose name is `value`.

  ### Arguments

  * `value` is the param as the client sent it, usually a string.

  * `allowed` is the list of atoms the page offers for this option.

  ### Returns

  * `{:ok, atom}` when `value` names one of the `allowed` atoms, or

  * `:error` otherwise, including for `nil`, `""` and any value that is
    not a string.

  ### Examples

      iex> LocalizePlaygroundWeb.Params.known_atom("wide", [:wide, :narrow])
      {:ok, :wide}

      iex> LocalizePlaygroundWeb.Params.known_atom("bogus", [:wide, :narrow])
      :error

  """
  @spec known_atom(term(), [atom()]) :: {:ok, atom()} | :error
  def known_atom(value, allowed) when is_binary(value) and value != "" and is_list(allowed) do
    Enum.find_value(allowed, :error, fn atom ->
      if Atom.to_string(atom) == value do
        {:ok, atom}
      end
    end)
  end

  def known_atom(_value, _allowed) do
    :error
  end

  @doc """
  Returns the currency code Localize knows whose name is `value`.

  The code is matched against `Localize.Currency.known_currency_codes/0`,
  ignoring case and surrounding whitespace, so no atom is made from the
  param.

  ### Arguments

  * `value` is the param as the client sent it, usually a string.

  ### Returns

  * `{:ok, currency_code}` when `value` names a known currency, or

  * `:error` otherwise, including for `nil`, `""` and any value that is
    not a string.

  ### Examples

      iex> LocalizePlaygroundWeb.Params.known_currency(" eur ")
      {:ok, :EUR}

      iex> LocalizePlaygroundWeb.Params.known_currency("XYZZY")
      :error

  """
  @spec known_currency(term()) :: {:ok, atom()} | :error
  def known_currency(value) when is_binary(value) do
    code =
      value
      |> String.trim()
      |> String.upcase()

    known_atom(code, Localize.Currency.known_currency_codes())
  end

  def known_currency(_value) do
    :error
  end

  @doc """
  Assigns each option whose param names one of its allowed atoms.

  ### Arguments

  * `socket` is the LiveView socket.

  * `params` is the event's params map.

  * `allowed_by_key` is a keyword list of each option's assign key and
    the atoms the page offers for it. The param is read under the key's
    name as a string.

  ### Returns

  * The socket, with every option whose param matched assigned. An
    option whose param is missing or names no allowed atom keeps its
    current value.

  """
  @spec assign_known_atoms(Phoenix.LiveView.Socket.t(), map(), keyword([atom()])) ::
          Phoenix.LiveView.Socket.t()
  def assign_known_atoms(socket, params, allowed_by_key) do
    Enum.reduce(allowed_by_key, socket, fn {key, allowed}, socket ->
      case known_atom(Map.get(params, Atom.to_string(key)), allowed) do
        {:ok, atom} -> assign(socket, key, atom)
        :error -> socket
      end
    end)
  end
end
