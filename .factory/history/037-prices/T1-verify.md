Verdict: PASS

## AC check
- AC2: ✅ `test_every_entry_is_sourced` loops every key in `entries` and asserts, per field, with the key in the message: `has("value")` + TYPE_INT/TYPE_FLOAT + `assert_gt(..., 0.0)`; `has("unit")` + non-empty String; `has("source")` + `begins_with("https://")`; `has("retrieved")` + date check. Any missing/invalid field fails a concrete assert — not tautological. Extra keys (`aws`, `note`, `unverified`) are never rejected. Empty-skeleton vacuous pass is packet-required and confirmed. Date validator edge cases verified by hand: 2026-02-30 rejected, 2028-02-29 accepted, 1900-02-29 rejected (correct Gregorian rule), non-digits and wrong length rejected.

## Runs
- `factory test tests/test_calibration.gd` → PASS
- `factory gate --item 37 --task 1` → PASS (lint, test)

## Scope
- 84 lines / 3 files: JSON skeleton matches packet byte-for-byte, test, and the required `.uid`. No `sim/`, `game/`, `docs/`, or existing test touched. No debug leftovers.

## Findings
- [nit] `tests/test_calibration.gd:16`: comment claims "this engine has no String.is_valid_date()" — Godot 4.7 (project.godot:7) does have it, and the packet specified using it. The hand-rolled `_is_retrieved_date` is functionally equivalent, so behavior is fine; either use the built-in or fix the comment so T2-T4 authors aren't misled.
- [nit] `tests/test_calibration.gd:52`: `doc["region"]` raises a runtime "invalid get" rather than a clean assert failure if the key is ever removed; `doc.get("region")` would fail more legibly (test still fails, so not blocking).
- [nit] `tests/test_calibration.gd:41`: after `assert_not_null(f)` fails, `f.get_as_text()` still runs on null; guard with `if f == null: return {}`-style early out (test still fails, so not blocking).
