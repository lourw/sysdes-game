## Goal
Make the built-in zoom reset button read "100%", "150%" and so on. Clicking it already resets the zoom.

## Read first (only these; use the line ranges)
- `game/build/build_view.gd:33-72` (`_ready`): where the graph is set up
- `tests/game/test_build_view.gd:1-37`: header (note the `PlayerInput` preload at line 5), helpers `_view()` and `_canvas()`, test style

## Do
- In `_ready`, find the button among `_graph.get_menu_hbox().get_children()`: it is the `Button` whose `tooltip_text` is "Zoom Reset". Keep it in `_zoom_reset: Button`.
- GraphEdit has no zoom-changed signal, so add `_process(_delta: float)` that sets the text to `"%d%%" % roundi(_graph.zoom * 100.0)` only when it differs from the current text. Also clear the icon there if it is not null, because GraphEdit sets it again on theme changes.
- Set the button's `custom_minimum_size.x` to 56 so the toolbar doesn't shift as the number changes.
- Guard against the button not being found.

## Verify
- Add test `test_zoom_reset_shows_the_percentage` in `tests/game/test_build_view.gd`, at the end of the file (it currently ends at line 276). The `PlayerInput` preload is already at the top of the file; use it. Await 2 frames after each change:
  - At the start the button's text is "100%" and its icon is null.
  - After `graph.zoom = 1.5` the text is "150%".
  - After clicking the button with `PlayerInput.click_control`, `graph.zoom` is 1.0 and the text is "100%".
- `factory test tests/game/test_build_view.gd` must pass, then the full gate

## Constraints
- Tests perform player actions (clicks, drags, keys) with `tests/helpers/player_input.gd`. Never emit a signal or call a handler in their place.
- Expected size: ~45 changed lines across 2 files. If it's much bigger, stop and report.
- Use static types everywhere.
- Don't touch: `sim/`, `addons/`, `game/run/`
