defmodule LocalizePlaygroundWeb.CollationViewTest do
  # Not async: the atom-table checks read a counter shared by the whole VM.
  use ExUnit.Case, async: false

  alias LocalizePlaygroundWeb.CollationView

  describe "normalize_reorder/1" do
    test "converts known codes to the atoms Localize.Collation takes" do
      assert [:digit, :Latn, :others] =
               CollationView.normalize_reorder(["digit", "Latn", "others"])
    end

    test "drops unknown codes without making an atom" do
      CollationView.normalize_reorder(["warmupQq1"])
      before = :erlang.system_info(:atom_count)

      codes = for index <- 1..20, do: "zzQq#{index}x"

      assert [:Grek] = CollationView.normalize_reorder(codes ++ ["", "Grek"])
      assert :erlang.system_info(:atom_count) == before
    end
  end

  describe "reorder_code?/1" do
    test "accepts the codes reorder_choices/0 offers" do
      assert Enum.all?(CollationView.reorder_choices(), fn {code, _label} ->
               CollationView.reorder_code?(code)
             end)
    end

    test "rejects anything else" do
      refute CollationView.reorder_code?("zzQq")
      refute CollationView.reorder_code?("")
      refute CollationView.reorder_code?(nil)
    end
  end
end
