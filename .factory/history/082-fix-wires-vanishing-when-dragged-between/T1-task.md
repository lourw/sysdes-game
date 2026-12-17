## Goal
Dragging a wire between ports must connect them. `GraphEdit.connection_request` sends 4 arguments (from_node, from_port, to_node, to_port). Our handler declares 5, so the call fails.

## Read first (only these; use the line ranges)
- `game/build/build_view.gd:126-133`: the broken handler
- `tests/game/test_build_view.gd:1-57`: helpers `_view()` and `_canvas()`, test style, hand-made emits
- `tests/game/test_main_flow.gd:28-115`: more hand-made emits

## Do
- First add the regression test below and see it fail with "Method expected 5 argument(s), but called with 4".
- In `_on_connection_request`, remove the `_type: int` parameter. Change nothing else in it.
- In both test files, drop the fifth argument (the last `, 0`) from every `connection_request.emit(...)`. Find them with `grep -rn 'connection_request.emit' tests`. Leave `disconnection_request.emit` alone: it already has 4.

## Verify
- Add test `test_dragging_between_ports_draws_a_wire` in `tests/game/test_build_view.gd`, right after `test_wiring_adds_edge`:
  - Add a client and an lb with `view.add_component`. Set their `position_offset` to (100, 150) and (400, 150), then `await wait_process_frames(3)`.
  - Start is `client.global_position + client.get_output_port_position(0)`. End is `lb.global_position + lb.get_input_port_position(0)`.
  - Send events with `get_viewport().push_input(event, true)`: left button press at start, about 10 `InputEventMouseMotion` steps to the end, left button release at the end.
  - Set both `position` and `global_position` on every event. Motion events also need `relative` and `button_mask = MOUSE_BUTTON_MASK_LEFT`.
  - Await 2 frames. Assert `design.edges == [[from_id, to_id]]` and `get_connection_list().size() == 1`.
  - Do not emit `connection_request` in this test: the engine must send it.
- `factory test tests/game/test_build_view.gd` and `factory test tests/game/test_main_flow.gd` must pass, then the full gate

## Constraints
- Expected size: ~60 changed lines across 3 files. If it's much bigger, stop and report.
- Use static types everywhere.
- Don't touch: `sim/`, `addons/`, `_on_disconnection_request`

## Out of scope
- `add_component` placement (separate ticket)
