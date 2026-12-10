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

# The Money pages format and parse amounts; they never convert between
# currencies, so ex_money's exchange-rate service, which polls a remote
# API, is not started.
config :ex_money, auto_start_exchange_rate_service: false

config :esbuild,
  version: "0.23.0",
  default: [
    args:
      ~w(js/app.js --bundle --target=es2020 --outdir=../priv/static/assets --external:/fonts/* --external:/images/*),
    cd: Path.expand("../assets", __DIR__),
    env: %{"NODE_PATH" => Path.expand("../deps", __DIR__)}
  ]

import_config "#{config_env()}.exs"
