defmodule LocalizePlaygroundWeb.AtomSafetyTest do
  @moduledoc """
  A source scan of `lib/` for calls that make atoms from strings.
  Atoms are never garbage-collected, so a request that turns its
  parameters into atoms can exhaust the atom table and stop the node.
  Option parameters go through `LocalizePlaygroundWeb.Params`, which
  matches each value against the atoms a page offers.

  Ported from `localize_inputs_playground`'s atom safety test.
  """

  use ExUnit.Case, async: true

  @lib_root Path.expand("../../lib", __DIR__)

  # Held as sources and compiled in the test, since a compiled regex
  # cannot be escaped into a module attribute on every supported Elixir.
  @forbidden [
    {~S/String\.to_atom\(/, "String.to_atom/1"},
    {~S/List\.to_atom\(/, "List.to_atom/1"},
    {~S/:erlang\.(binary|list)_to_atom\(/, ":erlang.binary_to_atom/1,2 or list_to_atom/1"},
    {~S/Module\.concat\(/, "Module.concat/1,2"}
  ]

  test "no code in lib/ makes atoms from strings" do
    patterns =
      for {source, label} <- @forbidden do
        {Regex.compile!(source, "u"), label}
      end

    violations =
      for file <- Path.wildcard(Path.join(@lib_root, "**/*.{ex,heex}")),
          {line, number} <- numbered_lines(file),
          not comment?(line),
          {pattern, label} <- patterns,
          Regex.match?(pattern, line) do
        "  #{Path.relative_to(file, @lib_root)}:#{number} (#{label})\n    #{String.trim(line)}"
      end

    assert violations == [], """
    Calls that make atoms from strings were found in lib/. Match the
    value against the known atoms with LocalizePlaygroundWeb.Params
    instead.

    #{Enum.join(violations, "\n\n")}
    """
  end

  defp numbered_lines(file) do
    file
    |> File.read!()
    |> String.split("\n")
    |> Enum.with_index(1)
  end

  defp comment?(line) do
    line
    |> String.trim_leading()
    |> String.starts_with?("#")
  end
end
