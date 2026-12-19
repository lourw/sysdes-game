Status: done
Gate: PASS (lint, test)
## Changed
- `sim/level_validator.gd`: added `_check_events`, `_check_patches` and `_check_work`; wired them into `validate` (events/patches when present) and into `_check_endpoints` (`work` when present). Each mirrors what the sim silently skips: events need kind crash|degrade, non-empty node, at >= 0, duration > 0, and degrade needs factor in [0,1); patches need non-empty name, deadline >= 0, and penalty >= 0 when given; work entries need a known op (checked via `Endpoints._class_for_op`, so acceptance can't drift from the sim) and count > 0 when given. Errors name file + entry + field, e.g. `level.json: events[1]: kind: expected crash or degrade, got String (explode)`. Added `EVENT_KINDS`/`WORK_OPS` consts (WORK_OPS is message text only).
- `tests/sim/test_level_validator.gd`: added `test_bad_event`, `test_bad_patch`, `test_bad_endpoint_work` (plus a clean-good-events test), each table-driven: one good entry plus one broken entry per rule, asserting exactly one error naming the entry index and the field.
## Tests
- `test_bad_event`: proves every malformed-event rule (non-Dictionary, bad/missing kind, missing/empty node, missing/negative at, missing/zero duration, missing/negative/1.0 factor on degrade) yields one error naming `events[1]` and the field; factor 0.0 and factor-less crash stay valid.
- `test_bad_patch`: proves non-Dictionary, missing/empty name, missing/negative deadline and negative penalty each yield one error naming `patches[1]` and the field.
- `test_bad_endpoint_work`: proves work-not-Array, non-Dictionary entry, unknown/missing op, and count <= 0 or non-numeric each yield one error naming `endpoints[1].work[i]` and the field.
- `tests/sim/test_levels_valid.gd` stays green (shipped level passes unchanged).
## Follow-ups
- Missing `penalty` on a patch is accepted (the sim defaults it to 0 and keeps the patch, so it isn't a silent skip); the packet didn't dictate this and I kept the validator faithful to "what the sim would skip".
- `WORK_OPS` duplicates the op list in the error message only; if new ops land in `Endpoints._class_for_op` (e.g. "call"), the message wording needs a touch.
