Status: done
Gate: PASS (lint, test)
## Changed
- `game/main.gd`: in `_ready`, after `_launch = $Launch`, Launch is reparented into the GraphEdit toolbar (`get_menu_hbox()`) behind a `VSeparator`, given `custom_minimum_size.x = 80` and an accent `font_color` (the amber from `game/run/health.gd`) so it stands out from the icon buttons. `_on_design_changed` now sets `tooltip_text` to "Connect a client to a db to launch" while disabled and "" when enabled. The `_launch` field is still the only handle; nothing else touched.
- `tests/game/test_main_flow.gd`: `_launch(m)` helper returns `m._launch` (node path no longer resolves); added `PlayerInput` preload, a `_hide_gut_panel` helper copied from `test_run_input.gd`, and the new test.
- `tests/game/test_autosave.gd`: `_launch(m)` helper returns `m._launch`.
## Tests
- `test_launch_sits_in_the_canvas_toolbar` in `tests/game/test_main_flow.gd`: Launch is the last child of the graph's `get_menu_hbox()` after a `VSeparator`; starts disabled with the hover explanation; `_wire_client_to_db` enables it and clears the tooltip; a real click (`PlayerInput.click_control`) puts `m.state` into "run" and `m._launch.is_visible_in_tree()` is false during the run. Written first; failed before the implementation.
- Existing launch/result/Retry tests, `test_autosave.gd` and `test_run_input.gd` (real-click Launch) still pass under the full gate.
## Follow-ups
- `_start_run` in `test_main_flow.gd` (and Retry in that file) still drive buttons with `pressed.emit()`; converting them to real clicks is a broader cleanup of that file, out of this packet's scope. The new test follows the real-input rule.
- The Launch node keeps its old anchor offsets in `main.tscn`; harmless inside the BoxContainer, but the scene could be simplified in a later pass.
