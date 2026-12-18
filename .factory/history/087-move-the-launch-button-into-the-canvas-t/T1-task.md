## Goal
Put the existing Launch button at the end of the canvas toolbar without changing what it does. Checked headless: after a reparent into `get_menu_hbox()`, a real mouse click on it still starts the run.

## Read first (only these; use the line ranges)
- `game/main.gd:10-58`: fields and `_ready`, where `_launch` is fetched (line 34) and connected
- `game/main.gd:106-116`: `_on_design_changed` and `_set_state`; they set `disabled` and `visible`
- `game/main.tscn:20-30`: the Launch node
- `tests/game/test_main_flow.gd:1-40`: helpers (including `_launch(m)` at 18-19); the first test (43-58) shows the style
- `tests/game/test_autosave.gd:10-11`: a second `_launch(m)` helper that looks the node up by path

## Do
- In `main.gd` `_ready`, after `_launch = $Launch` (line 34; `_build` is assigned just above), get the toolbar with `(_build.get_node("Layout/Graph") as GraphEdit).get_menu_hbox()`. Add a `VSeparator` to it, then call `_launch.reparent(toolbar, false)`.
- Keep using the `_launch` field everywhere. `$Launch` and `get_node("Launch")` no longer resolve after the move.
- Make it stand out: set `_launch.custom_minimum_size.x` to 80 and give its enabled text an accent color with `add_theme_color_override("font_color", ...)`.
- In `_on_design_changed` (line 106), set `_launch.tooltip_text` to "Connect a client to a db to launch" when disabled, and to "" when enabled.
- In `test_main_flow.gd`, make the `_launch(m)` helper return `m._launch`, and replace any other lookup of the `Launch` node path. Add `const PlayerInput := preload("res://tests/helpers/player_input.gd")` at the top for the new test's click (see `test_run_input.gd`).
- In `test_autosave.gd`, change the `_launch(m)` helper (lines 10-11) to `return m._launch`.

## Verify
- Add test `test_launch_sits_in_the_canvas_toolbar` in `tests/game/test_main_flow.gd`: `m._launch` is the last child of the graph's `get_menu_hbox()`. It starts disabled with the tooltip text. After a client-to-db wire (`_wire_client_to_db`) it is enabled with an empty tooltip.
- In the same test, set `m.state` through the real flow: click `_launch` with `PlayerInput.click_control`, then assert the state is "run" and `m._launch.is_visible_in_tree()` is false. If the click is swallowed, hide the GUT panel the way `test_run_input.gd`'s `_hide_gut_panel` does.
- The existing launch, result and Retry tests, plus `tests/game/test_autosave.gd` and `tests/game/test_run_input.gd`, must still pass
- `factory test tests/game/test_main_flow.gd` must pass, then the full gate

## Constraints
- Tests perform player actions (clicks, drags, keys) with `tests/helpers/player_input.gd`. Never emit a signal or call a handler in their place.
- Expected size: ~50 changed lines across 3 files. If it's much bigger, stop and report.
- Use static types everywhere.
- Don't touch: `sim/`, `addons/`, `game/run/`, `game/build/`
