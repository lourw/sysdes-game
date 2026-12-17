## Goal
Add `sim/level_validator.gd`: a static validator that takes a level Dictionary + its file path and returns one readable error per problem, each naming the file and the field. Parsing stays in `Level` (T1); this is the only validation gate.

## Read first (only these; use the line ranges)
- `sim/level.gd` (whole, from T1): the field list, types and defaults to validate against.
- `data/levels/sourdough_slice.json` (whole): a known-good file.
- `sim/simulator.gd:7` and `:137-153`: the known component types are exactly `client`, `lb`, `app`, `db`.
- `docs/03-simulation-model.md:38-45`: endpoint shape (`name`, `share`, `work`).
- `docs/03-simulation-model.md:88-92`: `forecast` legal values `full`|`fuzzy`|`words`|`none`.
- `tests/sim/test_traffic.gd:1-13`: GUT test style.

## Do
- Create `sim/level_validator.gd`, `class_name LevelValidator`, `extends RefCounted`, static funcs only.
- API: `static func validate(data: Dictionary, path: String) -> Array[String]` — empty array means valid; every error string is `"<path>: <field>: <problem>"` (e.g. `res://data/levels/x.json: curve: missing`). Collect all errors; never raise, never stop at the first.
- Required (missing → `missing` error; wrong type → `expected <type>` error): `id` non-empty String, `name` non-empty String, `length` int ≥ 1 (JSON gives floats; accept a float with no fractional part), `curve` non-empty Array whose every entry is a 2-element Array of numbers, `targets` Dictionary containing numeric `p99_ms` (≥ 0) and `error_rate` (0..1).
- Optional (validate only when present): `noise` number ≥ 0; `read_share` 0..1; `starting_cash` ≥ 0; `revenue_per_request` ≥ 0; `ticks_per_month` > 0; `client` Dictionary; `business_model` String; `forecast` one of the four modes; `palette` Array of Strings, each in `["client", "lb", "app", "db"]` — unknown entry → error naming the entry; `endpoints` Array of Dictionaries, each with a non-empty String `name` and numeric `share` in 0..1 (missing either → error naming `endpoints` and the offending index); `events` Array; `releases` Array.
- Commit `sim/level_validator.gd.uid`.

## Verify
- Add `tests/sim/test_level_validator.gd`:
  - `test_valid_file_has_no_errors`: parse `data/levels/sourdough_slice.json`, `validate(data, path)` → `assert_true(errors.is_empty(), str(errors))` (don't compare typed arrays with `assert_eq`).
  - `test_missing_field_names_file_and_field`: valid dict minus `curve` → `assert_eq(errors.size(), 1)`, `assert_string_contains(errors[0], "level.json")` (the path passed in) and `assert_string_contains(errors[0], "curve")`.
  - `test_unknown_component`: `palette = ["client", "quantum"]` → 1 error containing `palette` and `quantum`.
  - `test_bad_endpoint`: `endpoints = [{"share": 0.5}]` (no name) → 1 error containing `endpoints`; `endpoints = [{"name": "x", "share": 4.0}]` → 1 error containing `share`.
  - `test_bad_forecast`: `forecast = "crystal"` → 1 error containing `forecast`.
  - `test_length_must_be_positive`: `length = 0` → 1 error containing `length`.
- `factory test tests/sim/test_level_validator.gd` must pass, then the full gate.

## Constraints
- Expected size: ~80 changed lines across 3 files. If much bigger, stop and report.
- Pure function: no file I/O — the caller passes `path` only for the message. `RefCounted` + statics only (lint).
- Do not enforce endpoint `share` sums (see `sim/endpoints.gd:23-25`: shares are intentionally not normalized).
- Don't touch: `sim/simulator.gd`, `sim/level.gd`, `data/levels/*`, existing tests.

## Out of scope
- Loading/parsing (T1), cross-field or semantic checks beyond the list (e.g. curve vs `length`), new/changed level files (T3), per-error severity or line numbers.
