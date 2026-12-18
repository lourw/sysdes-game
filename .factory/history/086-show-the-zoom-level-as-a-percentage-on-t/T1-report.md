Status: done
Gate: PASS (lint, test)
## Changed
- `game/build/build_view.gd`: added `_zoom_reset: Button` member; in `_ready` it is found among `_graph.get_menu_hbox().get_children()` by tooltip "Zoom Reset" (guarded against not found) and given `custom_minimum_size.x = 56.0` so the toolbar doesn't shift; new `_process` polls `_graph.zoom` (GraphEdit has no zoom-changed signal) and sets the button text to `"%d%%" % roundi(_graph.zoom * 100.0)` only when it differs, and clears the icon each frame if GraphEdit set it again on a theme change.
- `tests/game/test_build_view.gd`: added `test_zoom_reset_shows_the_percentage` at the end of the file.
## Tests
- `test_zoom_reset_shows_the_percentage` in `tests/game/test_build_view.gd`: proves the button reads "100%" with a null icon at the start, "150%" after `graph.zoom = 1.5`, and that a real click via `PlayerInput.click_control` returns the zoom to 1.0 with the text back to "100%". Saw it fail before implementing (text "" and icon present), pass after.
## Follow-ups
- None. Docs needed no change (control help never mentioned the "1" icon).
