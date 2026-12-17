Status: done
Gate: PASS (lint, test)
## Changed
- `tests/game/test_player_input.gd`: added the four build-action tests, all driven through `PlayerInput` (real mouse/key events via `push_input`); added a local `_view()` helper. No signal is emitted and no handler is called to perform an action.
- `game/build/build_view.gd`: 3-line fix — Godot 4.7 emits `delete_nodes_request` with the selected node names array (`[&"app_1"]`), which made the 0-arg handler fail with "Method expected 0 argument(s)". Handler now takes `_nodes: Array = []`; the default keeps the existing bare `emit()` in `test_build_view.gd` working. Under the packet's 10-line game/build allowance.

## Tests
- `test_clicking_the_palette_adds_a_component` in `tests/game/test_player_input.gd`: a real click on the "Add app" palette button puts `app_1` in the design.
- `test_clicking_plus_raises_the_count` in `tests/game/test_player_input.gd`: a real click on the app node's `CountRow/Plus` raises the design count to 2.
- `test_dragging_a_wire_off_its_port_unplugs_it` in `tests/game/test_player_input.gd`: `drag` wires client→lb (edge + drawn wire asserted), then grabbing the wire at the lb's input port and releasing on empty canvas leaves no edge in the design and no wire on the canvas.
- `test_delete_key_removes_the_selected_component` in `tests/game/test_player_input.gd`: a real click on the node's title bar selects it and a real `KEY_DELETE` removes it from the design; this is the test that caught the engine-argument mismatch above.
- `factory test tests/game/test_player_input.gd`: PASS (6/6); `factory gate --item 95 --task 2`: PASS (lint, test).

## Follow-ups
- `_on_delete_nodes_request` ignores the node-names array (the editor is single-selection, so deleting `_selected` is equivalent). If multi-select is ever added, the handler should iterate the array.
- The older `tests/game/test_build_view.gd` cases (palette, wiring, count, delete) still drive handlers by emitting signals. Replacing them with the real-input equivalents proven here was not in T2's scope.

## Blocker
- none
