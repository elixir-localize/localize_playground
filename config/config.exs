import Config

config :localize_playground, LocalizePlaygroundWeb.Endpoint,
  url: [host: "localhost"],
  adapter: Bandit.PhoenixAdapter,
  render_errors: [
    formats: [html: LocalizePlaygroundWeb.ErrorHTML],
    layout: false
  ],
  pubsub_server: LocalizePlayground.PubSub,
  live_view: [signing_salt: "Uh4qO3Rn+0Xy9m2Zk8sI"]

config :phoenix, :json_library, JSON

# Use the `tz` library as the Elixir time zone database so DateTimes can be
# shifted between IANA zones (e.g., DateTime.shift_zone(dt, "Asia/Tokyo")).
config :elixir, :time_zone_database, Tz.TimeZoneDatabase

config :esbuild,
  version: "0.23.0",
  default: [
    args:
      ~w(js/app.js --bundle --target=es2020 --outdir=../priv/static/assets --external:/fonts/* --external:/images/*),
    cd: Path.expand("../assets", __DIR__),
    # The sibling directory resolves `import ... from "localize_number_inputs"`
    # while that library is a `path:` dependency, which Mix does not copy into
    # deps/. Remove it when mix.exs is back on the hex release.
    env: %{
      "NODE_PATH" =>
        Enum.join([Path.expand("../deps", __DIR__), Path.expand("../..", __DIR__)], ":")
    }
  ]

import_config "#{config_env()}.exs"
