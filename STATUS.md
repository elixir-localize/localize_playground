# Status

**Status:** demo only, 2026-12-10

**Blocked on:** localize_number_inputs ~> 0.4

A Phoenix playground for exercising the sibling libraries by hand. Never published to hex; no planned work of its own — it changes when the libraries it exercises change.

The Inputs tab uses `path:` dependencies on the local `localize` and `localize_number_inputs` (0.4.0) checkouts until `localize_number_inputs` 0.4 is published (Localize 1.13 already is); CI and a deploy cannot build it until then.
