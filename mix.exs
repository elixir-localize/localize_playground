defmodule LocalizePlayground.MixProject do
  use Mix.Project

  @version "0.1.0"

  def project do
    [
      app: :localize_playground,
      version: @version,
      elixir: "~> 1.20",
      start_permanent: Mix.env() == :prod,
      listeners: [Phoenix.CodeReloader],
      gettext: [fuzzy_threshold: 0.9],
      aliases: aliases(),
      releases: releases(),
      deps: deps()
    ]
  end

  def application do
    [
      mod: {LocalizePlayground.Application, []},
      extra_applications: [:logger, :runtime_tools, :inets, :ssl]
    ]
  end

  defp deps do
    [
      # Unreleased: Localize 1.13.0 (percent and per-mille parsing, the
      # `:permille` format) and localize_number_inputs 0.4.0 (the percent
      # input) are local checkouts until they are published. Switch both back
      # to hex requirements, `{:localize, "~> 1.13"}` and
      # `{:localize_number_inputs, "~> 0.4"}`, once they are, and remove the
      # sibling-directory NODE_PATH entry in config/config.exs.
      {:localize, path: "../localize", override: true},
      {:localize_number_inputs, path: "../localize_number_inputs"},
      # `Localize.Inputs.ValidationError` is matched on the Inputs page.
      {:localize_inputs_core, "~> 0.3"},
      {:localize_web, "~> 1.7"},
      {:calendrical, "~> 2.6"},
      {:mf2_wasm_editor, "~> 0.2"},
      {:phoenix, "~> 1.8"},
      # `Plug.Conn` is imported by the router and controller helpers.
      {:plug, "~> 1.20"},
      {:phoenix_html, "~> 4.4"},
      {:phoenix_live_view, "~> 1.2"},
      {:tz, "~> 0.28"},
      {:bandit, "~> 1.15"},
      {:gettext, "~> 1.1"},
      # Called directly by LocalizePlaygroundWeb.GettextPlural for
      # `Expo.PluralForms.plural_form/1`, so declared rather than left to
      # Gettext's own dependency on it.
      {:expo, "~> 1.1"},
      # Called directly (`Decimal.new/1` on the Inputs page, `Decimal.t()`
      # in UnitView), so declared rather than left to Localize's own
      # dependency on it.
      {:decimal, "~> 3.2"},
      {:makeup, "~> 1.2"},
      {:makeup_elixir, "~> 1.0"},
      {:esbuild, "~> 0.10", runtime: Mix.env() == :dev},
      {:phoenix_live_reload, "~> 1.7", only: :dev},
      {:plug_crypto, "~> 2.2", [env: :prod, hex: "plug_crypto", repo: "hexpm", optional: false]}
    ]
  end

  # Mix aliases bundle build/setup tasks so they can be invoked with
  # a single command (useful in CI and release scripts).
  defp aliases do
    [
      setup: ["deps.get", "assets.setup", "assets.build"],
      "assets.setup": ["esbuild.install --if-missing"],
      "assets.build": ["esbuild default"],
      "assets.deploy": ["esbuild default --minify", "phx.digest"]
    ]
  end

  # Release definition for `mix release`. Produces a self-contained
  # tarball under `_build/prod/rel/localize_playground/` that bundles
  # the Erlang runtime and every dependency — suitable for deploying
  # to a server without Elixir installed.
  defp releases do
    [
      localize_playground: [
        include_executables_for: [:unix],
        applications: [runtime_tools: :permanent],
        steps: [:assemble, :tar],
        strip_beams: Mix.env() == :prod
      ]
    ]
  end
end
