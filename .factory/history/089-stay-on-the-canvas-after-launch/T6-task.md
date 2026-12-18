## Goal
Dots must ride the drawn wires while the player pans, zooms and moves nodes, without spilling over the palette. The HUD must not cover the canvas toolbar.

## Read first (only these)
- `game/run/run_view.gd`: the whole file
- `game/run/run_view.tscn`: `Dots`, `Hud`, `Controls`
- `game/run/dot_layer.gd` (`set_edges`, `set_path`)
- `game/build/build_view.gd` (`canvas_rect`, `wire_points`)
- `game/run/perf_probe.gd` (`_ready`): the label's position
- `tests/game/test_main_flow.gd`: helpers and test style

## Do
- In the scene, put `Dots` inside a new `Control` named `Clip` with `clip_contents = true` and `mouse_filter = 2`. Update the `$Dots` lookup.
- Replace `_graph_edges` with edges holding `from_id`, `to_id`, `rate`, `key` and `path`.
- Add `_follow_wires()`: match `Clip`'s global position and size to `_canvas.canvas_rect()`, then for each edge store `_canvas.wire_points(from_id, to_id)` as `path` and pass it to `_dots.set_path`. Call it in `start` before `set_edges`, and at the top of every `_process`.
- When the run reaches its length, call `_dots.set_edges([])`.
- Move the HUD to the top right, left of the speed buttons: anchor it right, offsets about -640 to -152, right-aligned text.
- Move the PerfProbe label to about (156, 56), so it doesn't cover the palette or toolbar.

## Verify
- Add test `test_run_follows_the_canvas` in `tests/game/test_main_flow.gd`: wire client, app and db by dragging, set `length` to 1000, click Launch and `await wait_seconds(0.5)`.
  - `app_1` and `db_1` global rects don't intersect while `Metrics` shows.
  - Move app_1 to (500, 120), set zoom 1.5 and scroll_offset (40, 30), await 3 frames. Up to 20 dots each satisfy `not graph.get_closest_connection_at_point(dots.dot_position(i), 6.0).is_empty()`.
  - The HUD's global rect intersects neither `graph.get_menu_hbox()` nor `Controls`.
- `factory test tests/game/test_main_flow.gd` must pass, then the full gate

## Constraints
- Tests perform player actions (clicks, drags, keys) with `tests/helpers/player_input.gd`. Never emit a signal or call a handler in their place.
- Expected size: ~80 changed lines across 4 files. If it's much bigger, stop and report.
- One MultiMeshInstance2D for all dots. Use static types.
- Don't touch: `sim/`, `addons/`, `game/build/`
