Status: done
Gate: PASS (lint, test)
## Changed
- `game/build/build_view.gd`: at the end of `_ready`, added `_graph.grab_focus.call_deferred()` so the GraphEdit has keyboard focus as soon as the build view opens; in `_on_palette_pressed`, added `_graph.grab_focus()` after `add_component(type)` so the canvas regains focus after every Add-button click (the button takes focus when clicked).
- `tests/game/test_build_view.gd`: added `_space_drag()` helper + `test_space_drag_moves_the_canvas_without_a_click_first`.

## Tests
- `test_space_drag_moves_the_canvas_without_a_click_first` in `tests/game/test_build_view.gd`: proves Space + left-drag pans the canvas immediately when the view opens, and again right after a real click on the `db` palette button (asserts `scroll_offset` changed; also asserts `design.nodes.size() == 1` so the palette click demonstrably landed, meaning focus really moved to the button before the re-grab). Verified it fails with the two `grab_focus` calls removed and passes with them.

## Deviations from the packet (both forced by the engine, tested empirically)
1. "on every mouse event set keycode/physical_keycode = KEY_SPACE": Godot 4 mouse events have **no** `keycode` property — assigning it is a runtime SCRIPT ERROR (which itself fails the runner). GraphEdit reads the held Space from the `Input` singleton (`Input.is_key_pressed`), and `Viewport.push_input` does not update that state, so the Space down/up events go through `Input.parse_input_event` (the engine's own input entry point; it queues the event and updates the key state by the next process frame — hence one `await wait_process_frames(1)` after each key event). Still 100% real input events; no signal emission, no handler calls.
2. Drag point: the packet's implicit "empty part of the canvas" coordinates (right side) are covered by GUT's own `TestOutput` panel (global rect x 652..1266, y 34..621), which swallows the press and releases the GraphEdit's focus — the drag never reaches the canvas. Drag now starts at (450, 350), inside the GraphEdit (x 144..1280) and left of GUT's panel, empty in both phases (first node lands at x 204..354, y 40..151).
3. Size: 78 added lines vs the packet's ~50 — the extra is the inline held-key event construction the packet mandated; the production change is 7 lines.

## Follow-ups
- `tests/helpers/player_input.gd` has no "key held across a drag" helper; per the packet's DECIDED assumption the events stay inline here. If another task needs the same gesture, move `_space_drag` into the helper (and consider a helper note that `push_input` does not update `Input.is_key_pressed`, while `parse_input_event` updates it one frame later).
- General caveat for future canvas tests: GUT's `TestOutput` overlay covers canvas coordinates x≥652, y 34..621 during headless runs; player clicks for the GraphEdit must land outside it.
