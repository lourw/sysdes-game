Status: done
Gate: PASS (lint, test)
## Changed
- `sim/level_validator.gd`: added `const FIELDS: Array[String]` (every field in `Level`, plus `patches`, `skew`, `timeout`, `cache_fill_rate`, `region`, and `bonus_event` — the one other key read with `level.get(` in `sim/`, at `sim/scorer.gd:53`), and an end-of-`validate` loop appending `"<path>: <key>: unknown field"` for any top-level key not in `FIELDS`; keys starting with `_` are allowed as notes. Comment marks that a ticket adding a level field must add it to `FIELDS`.
- `tests/sim/test_level_validator.gd`: added `test_unknown_field`.
## Tests
- `test_unknown_field` in `tests/sim/test_level_validator.gd`: `tiks_per_month` on the valid shipped level yields exactly one error naming it and "unknown field"; `_note` yields none. Failed before the change (0 errors), passes after; full gate (lint + all tests, incl. `test_valid_file_has_no_errors` on the shipped level) passes.
## Follow-ups
- `region` is in `FIELDS` because the packet named it (docs/03 §2 schema example shows it), but no `sim/` code currently reads a top-level `region`; drop it if it should not be a level key.
- `bonus_event` is included via the packet's "any other key read with `level.get(`" rule; it has no entry in `sim/level.gd`, so `FIELDS` is now slightly ahead of `Level`'s field set (comment says so).
