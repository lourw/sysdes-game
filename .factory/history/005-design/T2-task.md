## Goal
Designs can be saved and reloaded.
## Read first
- `sim/design.gd`
- `tests/sim/test_design.gd`
## Do
- `to_dict() -> Dictionary` with `version: 1`, `nodes`, `edges`, as a deep copy. `static from_dict(d: Dictionary) -> Design`.
- JSON turns ints into floats: cast `count` back to int.
- `duplicate_design() -> Design`.
## Verify
- `test_json_round_trip`: stringify, parse, and compare `to_dict()` output.
- `test_duplicate_is_independent`.
## Constraints
- ~45 lines across 2 files.
