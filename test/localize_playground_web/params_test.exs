defmodule LocalizePlaygroundWeb.ParamsTest do
  use ExUnit.Case, async: true

  alias LocalizePlaygroundWeb.Params

  doctest Params

  describe "known_atom/2" do
    test "matches only the allowed atoms" do
      assert {:ok, :narrow} = Params.known_atom("narrow", [:wide, :narrow])
      assert :error = Params.known_atom("Narrow", [:wide, :narrow])
      assert :error = Params.known_atom("wide ", [:wide, :narrow])
    end

    test "rejects values that are not strings, and the empty string" do
      for value <- [nil, "", :wide, 1, %{}, ["wide"]] do
        assert :error = Params.known_atom(value, [:wide, :narrow, :""])
      end
    end

    test "returns an allowed nil as a match" do
      assert {:ok, nil} = Params.known_atom("nil", [nil])
    end
  end

  describe "assign_known_atoms/3" do
    test "assigns matching options and keeps the rest" do
      socket = %Phoenix.LiveView.Socket{
        assigns: %{__changed__: %{}, style: :wide, context: :format}
      }

      params = %{"style" => "narrow", "context" => "bogus"}

      socket =
        Params.assign_known_atoms(socket, params,
          style: [:wide, :narrow],
          context: [:format, :stand_alone],
          width: [:long, :short]
        )

      assert socket.assigns.style == :narrow
      assert socket.assigns.context == :format
      refute Map.has_key?(socket.assigns, :width)
    end
  end
end
