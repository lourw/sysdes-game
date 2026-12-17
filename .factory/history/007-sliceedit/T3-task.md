## Goal
Add or remove App instances in build mode.
## Read first
- `game/build/component_node.gd`
- `game/build/build_view.gd`
## Do
- App nodes show `- N +`. Emit `count_changed(id, count)`, and BuildView writes it to the design. Minimum 1, maximum 20.
## Verify
- `test_instance_count_updates_design_and_stops_at_one`.
## Constraints
- ~40 lines across 3 files.
