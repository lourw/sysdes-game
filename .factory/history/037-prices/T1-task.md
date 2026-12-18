## Goal
Create `data/calibration.json` as the single store for every AWS price, and a GUT test that fails if any entry lacks `value`, `unit`, `source` or `retrieved` (AC2). No prices yet — T2/T3/T4 fill entries in.

## Read first (only these; use the line ranges)
- `docs/07-aws-calibration.md:29-35` and `:51-53`: pricing method and the deliverable this file implements.
- `tests/sim/test_slice_level.gd:1-21`: pattern to copy for loading a `res://` JSON file with `FileAccess.open` + `JSON.parse_string` in a GUT test.
- `data/levels/sourdough_slice.json`: JSON file style in this repo.

## Do
1. Create `data/calibration.json` with exactly this skeleton (the `entries` object stays empty for now; T2/T3/T4 add one entry per price):

```json
{
    "region": "us-east-1",
    "currency": "USD",
    "pricing_model": "on-demand",
    "entries": {}
}
```

2. Create `tests/test_calibration.gd` (`extends GutTest`) with two tests:
   - `test_file_parses`: open `res://data/calibration.json`, assert non-null, `JSON.parse_string` gives a Dictionary, `region` == `"us-east-1"`, and `entries` is a Dictionary.
   - `test_every_entry_is_sourced` (the AC2 test): for every key in `entries`, assert the entry is a Dictionary and:
     - has `value` and it is a number (`TYPE_INT` or `TYPE_FLOAT`) `> 0.0`
     - has `unit` and it is a non-empty `String`
     - has `source` and it is a `String` with `begins_with("https://")`
     - has `retrieved` and `(e["retrieved"] as String).is_valid_date()`
     Include the entry key in every assert message. Extra keys (`aws`, `note`, `unverified`) must be allowed — do not reject them.
   With the empty skeleton both tests must pass (the loop test is vacuously true until entries land).

## Verify
- `factory test tests/test_calibration.gd` passes, then the full gate (`make test`, `make lint`).

## Constraints
- Expected size: ~75 changed lines across 2 files. If much bigger, stop and report.
- Static types everywhere (e.g. `var doc: Dictionary = ...`). Godot writes a `.uid` next to the new script — commit it too.
- Don't touch: `sim/`, `game/`, `docs/`, existing tests.

## Out of scope
- Recording any price (T2, T3, T4).
- A test that every expected key exists (T3 adds it once all entries land).
- Wiring calibration into `sim/` costs or `docs/03` §9.
