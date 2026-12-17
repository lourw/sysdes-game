## Goal
Place the four components on a canvas backed by a `Design`.
## Read first
- `docs/05-mvp-scope.md:52-63`
- `sim/design.gd`
## Do
- `game/build/build_view.tscn` and `build_view.gd` (`class_name BuildView extends Control`): palette `VBoxContainer` on the left, `GraphEdit` on the right, `var design: Design`.
- `game/build/component_node.gd` (`class_name ComponentNode extends GraphNode`): `setup(id, type)`; one left port and one right port. Client has only a right port and DB only a left port.
- `add_component(type: String) -> String` makes an id like `app_1`, updates the design and adds the node. The palette buttons call it.
- Deleting a selected node removes it from the design.
## Verify
Add `tests/game/test_build_view.gd` (use `add_child_autofree`): `test_palette_button_adds_component`, `test_delete_removes_component`.
## Constraints
- ~80 lines of script. The design is the source of truth, and the UI only mirrors it.
