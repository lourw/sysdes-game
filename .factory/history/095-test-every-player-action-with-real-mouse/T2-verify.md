Verdict: PASS

## AC check
- AC2: ✅ All four build actions are tested with real input via `tests/helpers/player_input.gd` (real `InputEventMouseButton`/`InputEventMouseMotion`/`InputEventKey` through `viewport.push_input`, never `emit_signal` or a handler call):
  - `test_clicking_the_palette_adds_a_component`: clicks `Layout/Palette/app` (asserts its text is "Add app"), then `design.nodes.has("app_1")`.
  - `test_clicking_plus_raises_the_count`: `click_control` on `CountRow/Plus`, asserts design count 2.
  - `test_dragging_a_wire_off_its_port_unplugs_it`: connects with `drag`, asserts the wire exists in both design and `GraphEdit.get_connection_list()`, drags from the lb input port to empty canvas, asserts both are empty. Non-tautological: the 1→0 edge transition is only reachable through GraphEdit's real drag-off → `disconnection_request` → `_on_disconnection_request` path.
  - `test_delete_key_removes_the_selected_component`: click on title bar (sets `_selected` via `node_selected`; if the click missed, `_selected` stays null and the delete would fail), then `press_key(KEY_DELETE)`; asserts design lost the node.
  - `factory test tests/game/test_player_input.gd` passes; `factory gate --item 95 --task 2` → PASS (lint, test) on this clean tree.

## Findings (FAIL only if at least one is blocking)
- None blocking. The `game/build/build_view.gd` change is the packet-sanctioned fix (<10 lines): Godot 4.7 (`config/features=4.7`) emits `delete_nodes_request` with an `Array[StringName]`, so the old zero-arg handler would arity-error on emit; the delete test would fail without the fix, so the change is both minimal and covered.
- [nit] `tests/game/test_player_input.gd:57,72` (count/delete tests): the component is created via `view.add_component(...)` as setup rather than a palette click. The packet's own Verify spec prescribes this and the constraint only forbids substituting the tested action, so this is compliant; worth remembering if a later task tightens "real input" to setup too.
- No tautologies found; no leftover debug code; `sim/` and `addons/` untouched; every input/layout change awaits 3 frames as required.
