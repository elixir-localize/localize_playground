# Playground consolidation

**Status:** in progress, 2026-12-10

Three apps demo the Localize input components, and each carries its own lock, CI workflow and fly app. This plan folds `localize_inputs_playground` and `money_input_playground` into `localize_playground`, so the Localize family has one playground at [playground.elixir-localize.com](https://playground.elixir-localize.com).

## Problem

* **localize_playground** — the CLDR explorer, a Phoenix LiveView app with twelve tabs. Its Inputs tab (`InputsLive`) shows `<.number_input>` and `<.percent_input>` from `localize_number_inputs`. Fly app `localize-playground`, served at playground.elixir-localize.com.

* **localize_inputs_playground** — a `Plug.Router` visualizer (`Localize.Inputs.Playground.Visualizer`) with Number (input, parse, format, locale), Unit (input), Money (input) and Date (input, range, range picker, live) pages. Fly app `localize-inputs-playground`, served at inputs.elixir-localize.com.

* **money_input_playground** — a `Plug.Router` visualizer (`MoneyInputPlayground.Visualizer`) for `ex_money_input`: an input page with the `:formatter_options` form (`FormatterOptionsForm`), and parse, format and locale tables in a money mode. Fly app `elixir-money-input`, served at elixir-money-input.fly.dev.

The number input is shown by all three, and the money input by two. The cost of three apps showed on 2026-12-10: the inputs playground's lock held Localize 1.5.0 under a `~> 1.12` requirement, and its CI had been red since 2026-12-01 without anyone noticing.

## Decision

`localize_playground` is the one playground. Its Inputs tab becomes a section with one page per input family, ported from the two visualizers, and the two other apps are retired.

* **One input section, four families.** Number, Date, Unit and Money, each with the pages its visualizer has today. The parse, format and locale tables are shared: one implementation with a number mode and a money mode, as `money_input_playground` already has, rather than two copies.

* **LiveView pages, plus one plain form.** The ported pages are LiveViews, like the rest of the app. The visualizers also showed the components in a plain HTML form posted to the server, which is the other way they are meant to be used, so one controller-rendered page keeps that path demonstrated: a form with one input of each family, posted and parsed on the server.

* **Old URLs redirect.** Every page of the two retired sites maps to its new page, so links in issues, blog posts and hexdocs keep working (table below).

* **Hex releases only.** The merged app depends on published versions of every library. `localize_number_inputs` 0.4 and the next `ex_money_input` are being released; the merge waits for them rather than reintroducing `path:` dependencies.

## URL map

| Old | New |
|---|---|
| inputs.elixir-localize.com/number/input | /inputs/number |
| inputs.elixir-localize.com/number/parse | /inputs/number/parse |
| inputs.elixir-localize.com/number/format | /inputs/number/format |
| inputs.elixir-localize.com/number/locale | /inputs/number/locale |
| inputs.elixir-localize.com/date/input, /date/range, /date/range-picker, /date/live | /inputs/date and its sub-pages |
| inputs.elixir-localize.com/unit/input | /inputs/unit |
| inputs.elixir-localize.com/money/input | /inputs/money |
| elixir-money-input.fly.dev/input | /inputs/money |
| elixir-money-input.fly.dev/parse, /format | /inputs/number/parse and /inputs/money/format by default, the other family when `mode` names it |
| elixir-money-input.fly.dev/locale | /inputs/money/locale |

Query parameters carry over unchanged where the new page takes the same one (`locale`, `currency`, `value`, the `fo_` formatter options), so a shared link keeps its state.

## Shape of the work

* **Dependencies.** Add `localize_datetime_inputs`, `ex_money_input` and `ex_money` at their latest hex versions, and move `localize` and `localize_number_inputs` from `path:` to `~> 1.14` and `~> 0.4`, dropping the sibling-directory `NODE_PATH` entry in `config/config.exs` (the existing TODO item).

* **JavaScript.** Register the hooks the date and money components need (`localize_datetime_inputs`, `money_input`, AutoNumeric) in the app's esbuild bundle beside the number-input hook.

* **Inputs section.** Turn `/inputs` into a section with a sub-navigation for the four families. Port each visualizer view to a LiveView or a function component; the rendering helpers in each visualizer's `Render` module become shared components.

* **Shared tables.** One parse, format and locale implementation with `:number` and `:money` modes, from `money_input_playground`'s views, which already have both.

* **Plain-form page.** A controller and template at `/inputs/form` that renders one input of each family in a standard form and shows what the server parses.

* **Redirects.** Old paths on this app (`/number/input` and the rest) redirect to the new ones, so pointing the old hostnames at this app is the whole migration. Which hostnames point here is a deploy change.

* **Tests.** Port the adversarial tests from `localize_inputs_playground` (`smoke_test.exs`, `atom_safety_test.exs`) and `money_input_playground` (`visualizer_test.exs`): bad locales, currencies, amounts and formatter options never crash a page, and no request interns an atom. Add a test for every redirect in the URL map.

* **Docs that link to the old sites.** `ex_money_input`'s README and `guides/integration.md` point at `money_input_playground`; `localize_inputs_playground`'s and `money_input_playground`'s READMEs describe themselves. Each points at the new pages instead, in the repository that owns it.

## Tasks

* [x] **Move to hex releases** — `localize ~> 1.14` and `localize_number_inputs ~> 0.4`, no `NODE_PATH` sibling entry. Landed 2026-12-10, with the Docker image moved to Elixir 1.20.5 on OTP 29.2 to match `mix.exs`.

* [x] **Add the date and money dependencies and hooks** — `localize_datetime_inputs`, `ex_money_input`, `ex_money` at their latest releases, and their hooks in the esbuild bundle. Landed 2026-12-10: 0.4.0, 0.4.0 and 6.4.0, all six hooks registered, the two stylesheets served and the `--mi-*` tokens mapped to the palette, and ex_money's exchange-rate service off. The date hooks are imported from `deps/` by path until a `localize_datetime_inputs` release ships its `package.json`.

* [x] **Inputs section with four families** — sub-navigation and the Number, Date, Unit and Money input pages, ported from the two visualizers. Landed 2026-12-10: `Inputs.NumberLive`, `Inputs.UnitLive`, `Inputs.DateLive` (input, range, range picker and the server-rendered `DatePickerLive` grid, with a calendar picker) and `Inputs.MoneyLive` (locale, default currency, embedded picker and preferred currencies). The range picker loses its popup after the first click in a `phx-change` form, a `localize_datetime_inputs` defect.

* [x] **Shared parse, format and locale tables** — one implementation with number and money modes, including the money currency table. Landed 2026-12-10: `Inputs.TablesLive` serves `/inputs/number/*` and `/inputs/money/parse`, `/format` and `/locale` (cast with `Money.Input.Cast`, `Money.to_string/2`, `Money.Input.Currency.currency_for_locale/2`), the text and currency kept in the URL, the currency defaulting to the locale's.

* [x] **Formatter options form on the Money page** — ported from `MoneyInputPlayground.Visualizer.FormatterOptionsForm`, reading the same `fo_` parameters. Landed 2026-12-10: `FormatterOptionsView` reads the parameters (no atoms made, refused values passed on as typed), and the page shows `validate/1`, `encode/1` and the `formatter_options={...}` attribute; the hook applies a changed option on the next patch.

* [x] **Plain-form page** — `/inputs/form`, controller-rendered, one input of each family. Landed 2026-12-10: `InputsFormController` and `InputsFormHTML` render the four components with `js={false}` in a posted form and show what each parser makes of the submission. Without its hook the unit picker cannot change the unit, a `localize_number_inputs` gap, so the unit field submits its default unit.

* [x] **Redirects for the old paths** — every row of the URL map, with a test each. Landed 2026-12-10: all of `localize_inputs_playground`'s number, date, unit and money paths, and `money_input_playground`'s `/input`, `/parse`, `/format` and `/locale`, `/parse` and `/format` following its `mode` parameter; its `/` stays the Locales page. Each is tested with and without a query string.

* [ ] **Port the adversarial tests** — from both visualizers' test suites. Landed: `InputsRoutesTest` (every Inputs page and old path with hostile locales, text, amounts, categories and parameter shapes) and `AtomSafetyTest` (no atom-making calls in `lib/`). The date and money pages joined the matrix with their parameter names, the formatter options with hostile steps, paddings, characters and wrong-case choices, and the plain form with hostile text and forged shapes in every posted field.

* [x] **Point the libraries' docs at the new pages** — `ex_money_input` README and integration guide, done in that repository. Landed 2026-12-10 in `money_input` (uncommitted there, `CHANGELOG` v0.4.1 Unreleased): the README, the guide's section 8 (now a list of the five pages) and the `Money.Input` moduledoc link `playground.elixir-localize.com/inputs/money`; the local-mount instructions for the retired app are gone. The links resolve once the playground is deployed.

* [ ] **Retire the two apps** — for Kip: point inputs.elixir-localize.com and elixir-money-input.fly.dev at `localize-playground`, destroy the two fly apps, set both repositories' `STATUS.md` to `archived` and archive them on GitHub.
