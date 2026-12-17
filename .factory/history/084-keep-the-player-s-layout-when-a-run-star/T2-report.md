Status: done
Gate: PASS (lint, test)
## Changed
- `game/build/build_view.gd`: `add_component` now connects the node's `position_offset_changed` to a new `_on_node_moved(node)` via `.bind(node)`, next to the existing `count_changed` connect. `_on_node_moved` (placed after `_on_count_changed`) writes `[position_offset.x, position_offset.y]` to `design.nodes[node.comp_id]["position"]` when the design has that id; it does not emit `design_changed`.
- `tests/game/test_build_view.gd`: added `test_moving_a_component_updates_the_design`.
## Tests
- `test_moving_a_component_updates_the_design` in `tests/game/test_build_view.gd`: adds a db, drags it by its title bar (300, 100) with `PlayerInput.drag`, asserts the node moved and that the design's position equals its `position_offset`. Failed before the fix (design stuck at (60,40) while the node sat at (360,140)), passes after.
## Follow-ups
- None.
