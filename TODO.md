# TODO

## Open

* [ ] **Import the date hooks by package name** — `assets/js/app.js` imports `localize_datetime_inputs` from `deps/` by path because 0.4.0 ships no `package.json`. Switch to `import ... from "localize_datetime_inputs"` once the release that adds it (0.4.1, unreleased) is on hex.

* [ ] **Forged locale parameters crash nine pages** — `?locale[a]=1` answers 500 on Calendars, Collation, Dates, Durations, Intervals, Lists, Messages, Numbers and Units (and `locale[]` on Collation and Numbers), because each mount reads `params["locale"]` without checking it is a string. Fix the mounts and extend `InputsRoutesTest`'s hostile-parameter matrix to every page.

* [ ] **Per-mille input on the Inputs tab** — add it beside `<.percent_input>` once `localize_number_inputs` has one.

* [ ] **Seed word lists for minority and indigenous languages** — 27 tailored locales still fall back to the `en` seed list; each needs a curated 10-word list that moves under its tailoring. The locale table is in [plans/collation-seed-words.md](plans/collation-seed-words.md).

* [ ] **Better seed lists for the covered locales** — some of the ~50 existing lists lean on "first letter per alphabet letter" rather than tailoring-sensitive word pairs.

* [ ] **Remaining tabs** — Dates & Times, Units, Messages, Calendars and Lists are disabled in the header; each needs its own tab-rendering LiveView modelled on `NumbersLive` and `CollationLive`.

## In progress

* [ ] **Fold the two input playgrounds into this app** — `localize_inputs_playground` and `money_input_playground` become this app's Inputs section, and the two apps are retired. The section, its Number and Unit pages, the number parse, format and locale tables, the redirects for the old number and unit paths, the adversarial and atom-safety tests for those pages, hex dependencies, the date and money dependencies and hooks, the Date and Money pages with their redirects, the money parse, format and locale tables, the formatter options form, and the plain-form page have landed. Plan and tasks in [plans/playground-consolidation.md](plans/playground-consolidation.md).

## Blocked

* [ ] **Hebrew numeric months misparse in common years** — `Localize.Date.parse/2` reads a numeric month by CLDR's 13-month numbering, so in a common year such as 5786 it rejects month 6 and reads months 7 to 12 one lower, while month names parse correctly. `/inputs/date` with the Hebrew calendar then shows a parse that disagrees with the ISO carrier. Fixed in Localize `43029ab1`; blocked on localize 1.14.1 reaching hex, then bump the requirement.

## Done

* [x] **Inputs on the new releases** — `localize_number_inputs` 0.5.0 (per mille field on the Number page), `localize_datetime_inputs` 0.4.1 (range picker stays open through a patch; hooks imported by package name) and `localize_inputs_core` 0.3.1; picker labels follow the page's locale. 2026-12-10.

* [x] **Inputs tab on hex releases** — `localize ~> 1.14` and `localize_number_inputs ~> 0.4` from hex, the sibling `NODE_PATH` entry gone. 2026-12-10.

* [x] **`-u-kr` reorder-code editor and Han tailoring** — both working as of Localize 0.12.
