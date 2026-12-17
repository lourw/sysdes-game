Status: done
Gate: PASS (lint, test)
## Changed
- `sim/design.gd`: added `to_dict()` (deep copy with `version: 1`, `nodes`, `edges`), `static from_dict()` (rebuilds via `add_node` so defaults apply, casts `count` back to int after JSON float coercion, stringifies edge endpoints), and `duplicate_design()` via to_dict/from_dict.
- `tests/sim/test_design.gd`: added `test_json_round_trip` and `test_duplicate_is_independent`.
## Tests
- `test_json_round_trip` in `tests/sim/test_design.gd`: proves a design with non-default size/count/config/position survives `JSON.stringify` → `parse_string` → `from_dict` with `to_dict()` output equal, `count` is TYPE_INT after the round trip, and `version` is 1.
- `test_duplicate_is_independent` in `tests/sim/test_design.gd`: proves mutating the copy (new node, nested count, appended edge) leaves the original untouched and vice versa.
## Follow-ups
- `from_dict` trusts stored edges (no cycle/duplicate validation on load) so a saved design loads byte-for-byte; a validating loader for user-supplied JSON could be added later.
- No doc update needed: docs mention URL/save serialization (04-tech-stack) but prescribe no format, so `version: 1` introduces none to conflict with.
