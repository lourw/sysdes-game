## Goal
Use the component registry as the one list of valid types, so new components can't be forgotten here again.

## Read first (only these; use the line ranges)
- `sim/level_validator.gd:1-55`: the `COMPONENTS` constant, the header comment and the palette check
- `sim/components/registry.gd` (`TYPES`): type string to script
- `tests/sim/test_level_validator.gd:10-35`: the `_valid()` helper and `test_unknown_component`

## Do
- Write the test first and see it fail.
- Remove `COMPONENTS`. In the palette check, accept an entry only if it is a String and `ComponentRegistry.TYPES.has(entry)`.
- Fix the header comment: component types are those in `sim/components/registry.gd`.

## Verify
- Add test `test_every_registered_component_is_valid` in `tests/sim/test_level_validator.gd`: palette `["client", "lb", "app", "db", "replica", "cache", "cdn", "queue", "worker"]`, written out literally, gives no errors. Keep `test_unknown_component` passing.
- `factory test tests/sim/test_level_validator.gd` must pass, then the full gate

## Constraints
- Expected size: ~20 changed lines across 2 files
- Don't touch: `sim/components/registry.gd`, the other validator checks

## Out of scope
- Checking that a level's palette makes it winnable
