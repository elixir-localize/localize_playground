defmodule LocalizePlaygroundWeb.GettextPluralTest do
  use ExUnit.Case, async: true

  alias LocalizePlaygroundWeb.GettextPlural

  describe "nplurals/1 and plural/2" do
    test "use a known locale's own rules" do
      assert GettextPlural.nplurals("ru") == 3
      assert GettextPlural.plural("ru", 5) == 2
    end

    test "fall back to the language's rules for a script or territory form" do
      assert GettextPlural.nplurals("zh-Hans") == GettextPlural.nplurals("zh")
      assert GettextPlural.nplurals("pt-BR") == GettextPlural.nplurals("pt")
      assert GettextPlural.plural("en-GB", 1) == 0
      assert GettextPlural.plural("en-GB", 2) == 1
    end

    test "raise Gettext's UnknownLocaleError for an unknown language" do
      assert_raise Gettext.Plural.UnknownLocaleError, fn -> GettextPlural.nplurals("zzz") end

      assert_raise Gettext.Plural.UnknownLocaleError, fn ->
        GettextPlural.plural("zzz-Latn", 1)
      end
    end
  end
end
