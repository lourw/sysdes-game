## Goal
Prove the pipeline on real data: a test that every file in `data/levels/` loads and validates, and migrate `sourdough_slice.json` to the full schema so the test exercises the new fields.

## Read first (only these; use the line ranges)
- `sim/level.gd` + `sim/level_validator.gd` (whole, from T1/T2): the API the test drives.
- `data/levels/sourdough_slice.json` (whole): the one shipped file to migrate.
- `tests/sim/test_slice_level.gd:8-21`: how the slice file is loaded today — its existing keys and values must keep working.
- `tests/sim/test_traffic.gd:1-13`: GUT style.

## Do
- Add `tests/sim/test_levels_valid.gd`:
  - `test_every_level_file_validates`: `DirAccess.open("res://data/levels")`, iterate `get_files()`, keep `*.json` (skip `*.uid`, hidden files); for each, read via `FileAccess`, `JSON.parse_string`, then `LevelValidator.validate(data, path)` and `assert_true(errors.is_empty(), "%s -> %s" % [path, errors])`. Fail the test (not crash) on a directory that contains no `.json` files with a message.
  - `test_every_level_file_loads_typed`: same enumeration; for each, `Level.load_file(path)` → `assert_ne(lv.id, "")`, `assert_gt(lv.length, 0)`, `assert_false(lv.curve.is_empty())`.
- Migrate `data/levels/sourdough_slice.json`: keep every existing key and value byte-identical (`id`, `name`, `length`, `curve`, `read_share`, `starting_cash`, `revenue_per_request`, `ticks_per_month`, `targets`); add the new schema fields:
  - `"client": {"name": "Sourdough Subscription"}`
  - `"business_model": "subscription"`
  - `"forecast": "full"`
  - `"palette": ["client", "lb", "app", "db"]`
  - `"endpoints"`: two entries summing to 1.0 that mirror `read_share` 0.9, e.g. `{"name": "GET /feed", "share": 0.9, "work": [{"op": "read", "entity": "posts", "count": 1}]}` and `{"name": "POST /sub", "share": 0.1, "work": [{"op": "write", "entity": "subs", "count": 1}]}` (shape: docs/03 §2).
  - `"events": []`, `"releases": []`
- Keep tabs (the file's existing indentation); valid JSON, no trailing commas.

## Verify
- `factory test tests/sim/test_levels_valid.gd` must pass.
- `factory test tests/sim/test_slice_level.gd` must still pass unchanged (proves the migration is backward compatible).
- Full gate.

## Constraints
- Expected size: ~40 changed lines across 2 files. If much bigger, stop and report.
- No changes under `sim/` — if the validator or loader is in the way, report it instead of editing.
- Don't touch: existing tests, `sim/`, `game/`.

## Out of scope
- New level files (chapter content is M7). Dialogue, achievements, reference solution fields. Wiring `Level` into `Simulator`.
