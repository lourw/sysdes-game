Status: done
Gate: PASS (lint, test)
## Changed
- `game/run/run_view.tscn`: `Dots` moved under a new `Control` named `Clip` with `clip_contents = true` and `mouse_filter = 2` (dots stay inside the canvas, input passes through). HUD re-anchored top-right, offsets -640..-152, right-aligned text, clear of the speed buttons (1140+) and the canvas toolbar.
- `game/run/run_view.gd`: edges are now `{from_id, to_id, rate, key, path}` (no more design-space `from`/`to` positions). Added `_follow_wires()`: matches `Clip`'s global position/size to `_canvas.canvas_rect()` and refreshes every edge's `path` from `_canvas.wire_points(from_id, to_id)`, pushing it via `_dots.set_path`. Called in `start` before `set_edges` and at the top of every `_process`, so dots ride the drawn curved wires through pan, zoom and node moves. When the run reaches its length, `_edges` is emptied and `_dots.set_edges([])` hides the dots (the later `_update_dots` re-applies the empty list idempotently).
- `game/run/perf_probe.gd`: perf label moved from (12, 12) to (156, 56), clear of the palette and canvas toolbar.
- `tests/game/test_main_flow.gd`: added `test_run_follows_the_canvas`.
## Tests
- `test_run_follows_the_canvas` in `tests/game/test_main_flow.gd`: wires client→app→db by real port drags, launches with a real click, awaits 0.5 s; asserts app_1 and db_1 global rects don't intersect while both show Metrics; moves app_1 to (500, 120), sets zoom 1.5 and scroll_offset (40, 30), awaits 3 frames; then every visible dot (up to 20) satisfies `not graph.get_closest_connection_at_point(dots.dot_position(i), 6.0).is_empty()`; and the HUD's global rect intersects neither `graph.get_menu_hbox()` nor `Controls`. Proves AC3 (dots stay on drawn wires) and AC4 (no run-UI overlap).
- `factory test tests/game/test_main_flow.gd`: PASS (7/7). Full gate: PASS (lint, test).
## Follow-ups
- None. Diff is 105+/14- across the 4 packet files; 61 of the insertions are the required test, production change is ~44 lines, in line with the ~80 estimate.
