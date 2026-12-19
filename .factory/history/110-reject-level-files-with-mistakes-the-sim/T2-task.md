## Goal
A misspelled field name can't slip through.
## Read first (only these)
- `sim/level_validator.gd` (`validate`): add the check at the end
- `sim/level.gd`: the known fields
- `tests/sim/test_level_validator.gd`: style
## Do
- Add `const FIELDS: Array[String]` with every field in `Level`, plus `patches`, `skew`, `timeout`, `cache_fill_rate`, `region` and any other key read with `level.get(` or `_level.get(` in `sim/`. Report any other top-level key as "unknown field". Keys starting with `_` are allowed as notes.
- Comment that a ticket adding a level field must add it here.
## Verify
- Add `test_unknown_field` in `tests/sim/test_level_validator.gd`: `tiks_per_month` gives one error naming it; `_note` gives none.
- The full gate must pass.
## Constraints
- Expected size: ~25 changed lines plus the test.
