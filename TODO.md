# TODO

## Open

* [ ] **Forged locale parameters crash nine pages** — `?locale[a]=1` answers 500 on Calendars, Collation, Dates, Durations, Intervals, Lists, Messages, Numbers and Units (and `locale[]` on Collation and Numbers), because each mount reads `params["locale"]` without checking it is a string. Fix the mounts and extend `InputsRoutesTest`'s hostile-parameter matrix to every page.

* [ ] **Inputs tab on hex releases** — switch `localize` and `localize_number_inputs` back from `path:` dependencies to `~> 1.13` and `~> 0.4`, and drop the sibling-directory `NODE_PATH` entry in `config/config.exs`, once both are published.
* [ ] **Per-mille input on the Inputs tab** — add it beside `<.percent_input>` once `localize_number_inputs` has one.
* [ ] **Seed word lists for minority and indigenous languages** — 27 tailored locales still fall back to the `en` seed list; each needs a curated 10-word list that moves under its tailoring. The locale table is in [plans/collation-seed-words.md](plans/collation-seed-words.md).
* [ ] **Better seed lists for the covered locales** — some of the ~50 existing lists lean on "first letter per alphabet letter" rather than tailoring-sensitive word pairs.
* [ ] **Remaining tabs** — Dates & Times, Units, Messages, Calendars and Lists are disabled in the header; each needs its own tab-rendering LiveView modelled on `NumbersLive` and `CollationLive`.

## In progress

* [ ] **Fold the two input playgrounds into this app** — `localize_inputs_playground` and `money_input_playground` become this app's Inputs section, and the two apps are retired. The section, its Number and Unit pages, the number parse, format and locale tables, the redirects for the old number and unit paths, and the adversarial and atom-safety tests for those pages have landed. Plan and tasks in [plans/playground-consolidation.md](plans/playground-consolidation.md).

## Done

* [x] **`-u-kr` reorder-code editor and Han tailoring** — both working as of Localize 0.12.
