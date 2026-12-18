Status: done
Gate: PASS (lint, test)
## Changed
- `sim/level_validator.gd`: removed the `COMPONENTS` constant; the palette check now accepts an entry only if it is a `String` and `ComponentRegistry.TYPES.has(entry)`; header comment updated to point at `sim/components/registry.gd` as the list of component types.
- `tests/sim/test_level_validator.gd`: added `test_every_registered_component_is_valid`.
## Tests
- `test_every_registered_component_is_valid` in `tests/sim/test_level_validator.gd`: proves a palette listing all nine registered types (client, lb, app, db, replica, cache, cdn, queue, worker) validates with no errors. Written first and observed failing (4 "unknown component" errors) before the fix.
- `test_unknown_component` in `tests/sim/test_level_validator.gd`: still passes — an unregistered type ("quantum") is rejected by name.
- Full gate (lint + all GUT tests) passes.
## Follow-ups
- None. Checking palette winnability is out of scope per the packet.
