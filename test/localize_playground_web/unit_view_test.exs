defmodule LocalizePlaygroundWeb.UnitViewTest do
  use ExUnit.Case, async: true

  alias LocalizePlaygroundWeb.UnitView

  doctest UnitView, only: [select_category_and_unit: 3, units_for_category: 2]

  @units [{"empty", []}, {"length", ["foot", "meter"]}, {"mass", ["gram", "pound"]}]

  describe "select_category_and_unit/3" do
    test "keeps the category and takes a submitted unit that belongs to it" do
      assert {"length", "foot"} =
               UnitView.select_category_and_unit(@units, {"length", "meter"}, {"length", "foot"})
    end

    test "ignores a submitted unit from another category" do
      assert {"length", "meter"} =
               UnitView.select_category_and_unit(@units, {"length", "meter"}, {"length", "gram"})
    end

    test "snaps to the first unit when the category changes" do
      assert {"mass", "gram"} =
               UnitView.select_category_and_unit(@units, {"length", "meter"}, {"mass", "pound"})
    end

    test "selects no unit for an offered category without units" do
      assert {"empty", ""} =
               UnitView.select_category_and_unit(@units, {"length", "meter"}, {"empty", "foot"})
    end

    test "ignores a category the page does not offer" do
      for category <- ["bogus", "", nil, :length, 42, %{}] do
        assert {"length", "meter"} =
                 UnitView.select_category_and_unit(@units, {"length", "meter"}, {category, nil})
      end
    end

    test "honours the unit when the submitted category is not offered" do
      assert {"length", "foot"} =
               UnitView.select_category_and_unit(@units, {"length", "meter"}, {"bogus", "foot"})
    end

    test "works with the real unit data" do
      units = UnitView.units_by_category()
      {category, [first | _]} = Enum.find(units, &match?({_, [_ | _]}, &1))

      assert {^category, ^first} =
               UnitView.select_category_and_unit(units, {"length", "meter"}, {category, "bogus"})
    end
  end
end
