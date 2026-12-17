## Goal
Add `sim/level.gd`: a typed `Level` (`RefCounted`) that loads a level JSON file into typed fields, so callers stop passing bare Dictionaries. Parsing only — validation is T2's job.

## Read first (only these; use the line ranges)
- `data/levels/sourdough_slice.json` (whole file, 11 lines): the shipped level; its keys are the core field set.
- `sim/simulator.gd:24-35` and `:113-114`: level keys the sim reads (`starting_cash`, `read_share`, `ticks_per_month`, `revenue_per_request`).
- `sim/traffic.gd:13-15`: `curve` and `noise` keys.
- `sim/slice_result.gd:11-14`: `targets` key.
- `docs/03-simulation-model.md:87-92`: curve keyframes and `forecast` modes (`full`|`fuzzy`|`words`|`none`).
- `tests/sim/test_slice_level.gd:8-21`: file-load + assert style to copy into the test.

## Do
- Create `sim/level.gd`, `class_name Level`, `extends RefCounted` (no Node — `make lint` enforces purity; `FileAccess` is fine).
- Statically typed fields with defaults, matching the schema (later items extend it):
  - Required-shaped: `id: String = ""`, `name: String = ""`, `length: int = 0`, `curve: Array = []`, `targets: Dictionary = {}`
  - Optional scalars: `noise: float = 0.0`, `read_share: float = 1.0`, `starting_cash: float = 0.0`, `revenue_per_request: float = 0.0`, `ticks_per_month: float = INF` (mirrors `simulator.gd:113`)
  - New schema fields, typed by shape: `client: Dictionary = {}`, `business_model: String = ""`, `endpoints: Array = []`, `events: Array = []`, `releases: Array = []`, `palette: Array = []`, `forecast: String = ""`
- `static func from_dict(data: Dictionary) -> Level`: one `data.get(...)` per field; `int(...)` for `length`, `float(...)` for the float fields (JSON parses numbers as float).
- `static func load_file(path: String) -> Level`: `FileAccess.open` + `JSON.parse_string` + `from_dict`. No error handling beyond that — T2's validator and the tests catch bad files.
- Doc comment on the class citing `docs/03-simulation-model.md` §2 and `docs/05-mvp-scope.md:135`.
- Commit the Godot-generated `sim/level.gd.uid` alongside the script.

## Verify
- Add `tests/sim/test_level.gd` (style: `tests/sim/test_traffic.gd:1-13`):
  - `test_load_file_typed`: `Level.load_file("res://data/levels/sourdough_slice.json")` → `assert_eq(lv.id, "sourdough_slice")`, `assert_eq(lv.length, 600)` (int, not float), `assert_eq(lv.read_share, 0.9)`, `assert_eq(float(lv.curve[0][1]), 200.0)`, `assert_true(lv.targets.has("p99_ms"))`.
  - `test_defaults_from_minimal_dict`: `Level.from_dict({"id": "x", "length": 1, "curve": [[0, 1.0]], "targets": {}, "name": "x"})` → `noise == 0.0`, `forecast == ""`, `palette.is_empty()`, `ticks_per_month == INF`.
- `factory test tests/sim/test_level.gd` must pass, then the full gate.

## Constraints
- Expected size: ~75 changed lines across 3 files (`sim/level.gd` + `.uid` + test). If much bigger, stop and report.
- Static types everywhere (project rule).
- Don't touch: `sim/simulator.gd`, `sim/traffic.gd`, `data/levels/*`, existing tests.

## Out of scope
- Validation or error messages (T2). Wiring `Level` into `Simulator` (later item). Editing the slice JSON (T3). Fields beyond the list above (dialogue, achievements, reference solution).
