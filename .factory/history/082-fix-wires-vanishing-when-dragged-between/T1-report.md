Status: done
Gate: PASS (lint, test)
## Changed
- `game/build/build_view.gd`: `_on_connection_request` now takes the 4 arguments Godot emits (dropped `_type: int`); body untouched.
- `tests/game/test_build_view.gd`: added regression test `test_dragging_between_ports_draws_a_wire` (real mouse events via `push_input`, no hand-made emit); dropped the 5th argument from the 3 hand-made `connection_request.emit` calls.
- `tests/game/test_main_flow.gd`: dropped the 5th argument from the 9 hand-made `connection_request.emit` calls; `disconnection_request.emit` left as-is.

## Tests
- `test_dragging_between_ports_draws_a_wire` in `tests/game/test_build_view.gd`: drags between a client's output port and an lb's input port with real press/motion/release events and asserts the edge is in the design and one wire is drawn. Before the fix it failed with "Method expected 5 argument(s), but called with 4"; after the fix it passes.
- `factory test tests/game/test_build_view.gd`: PASS
- `factory test tests/game/test_main_flow.gd`: PASS
- `factory gate --item 82 --task 1`: PASS (lint, test)

## Follow-ups
- None. Note for reviewers: in Godot 4 mouse-button events set `pressed` (base `InputEvent` property), not `button_pressed`; the packet's sketch implied the latter.
