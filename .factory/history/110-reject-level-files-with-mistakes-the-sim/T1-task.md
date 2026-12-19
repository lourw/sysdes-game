## Goal
Anything the sim would silently skip is an error in the level file.
## Read first (only these)
- `sim/level_validator.gd` (`validate`): the order of checks
- `sim/level_validator.gd` (`_check_endpoints`): the style to copy
- `sim/events.gd` (`_init`): what makes an event malformed
- `sim/simulator.gd` (`_init`): what makes a patch malformed
- `sim/endpoints.gd` (`_class_for_op`): the known ops
- `tests/sim/test_level_validator.gd`: style
## Do
- Events: a Dictionary with `kind` crash or degrade, a non-empty `node`, `at` >= 0, `duration` > 0, and for degrade a `factor` from 0 up to but not including 1.
- Patches: a Dictionary with a non-empty `name`, `deadline` >= 0 and `penalty` >= 0.
- Endpoint `work`, when present: an array of Dictionaries with a known `op` and, if given, a `count` above 0.
- Name the entry, e.g. `events[1]: kind: ...`.
## Verify
- In `tests/sim/test_level_validator.gd`: `test_bad_event`, `test_bad_patch` and `test_bad_endpoint_work`, each with one good entry and one broken entry per rule, checking the count and the field name.
- `tests/sim/test_levels_valid.gd` must stay green.
## Constraints
- Expected size: ~60 changed lines plus tests. Don't touch `data/`.
