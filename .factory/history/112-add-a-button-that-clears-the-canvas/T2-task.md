## Goal
Give players a "Clear" button in the canvas toolbar that asks first, then calls `clear_canvas()`.

## Read first (only these)
- `game/build/build_view.gd` (`_ready`, `set_locked`, `clear_canvas`): where the button is built and hidden
- `game/main.gd:30-60`: Main appends a separator and Launch to the same toolbar after BuildView is ready
- `tests/game/test_run_input.gd:1-118`: helpers and real-click tests to copy
- `tests/helpers/player_input.gd` (`click_control`): clicks through the control's own viewport, so it works on dialog buttons
- `docs/05-mvp-scope.md:19`: the UI row of the In scope table
- `docs/06-player-experience.md:50-60`: build-mode editor features

## Do
- In BuildView `_ready`, add a Button named "Clear", text "Clear", tooltip "Clear the canvas and start over", to `_graph.get_menu_hbox()`. Keep it in a `_clear_button` field. Main's separator and Launch must still come last.
- Add a ConfirmationDialog child of BuildView in a `_clear_dialog` field: text "Clear the canvas? This removes every component and wire.", OK button text "Clear". Pressing the button calls `popup_centered()`; the `confirmed` signal calls `clear_canvas()`.
- After the dialog is confirmed or canceled, call `_graph.grab_focus()` so Space + drag still pans.
- In `set_locked`, set `_clear_button.visible = not locked`.
- `docs/05-mvp-scope.md:19`: add "clear canvas" to the graph editor list.
- `docs/06-player-experience.md`: next to Undo/redo, add a bullet saying Clear wipes the canvas back to one client after a confirmation, in build mode only.

## Verify
In `tests/game/test_run_input.gd`, every click through `PlayerInput.click_control`:
- Add test `test_clicking_clear_and_confirming_empties_the_canvas`: wire client -> db, click Clear, wait 2 frames, assert the dialog is visible, click `get_ok_button()`. Assert only `client_1` remains, there are no edges, and Launch is disabled.
- Add test `test_cancelling_clear_keeps_the_design`: the same, but click `get_cancel_button()`; `to_dict()` equals the copy taken before.
- Add test `test_clear_is_hidden_outside_build_mode`: Clear is visible in build mode, hidden after clicking Launch, still hidden on the result screen, and visible again after clicking Retry.
- `factory test tests/game/test_run_input.gd` and `factory test tests/game/test_main_flow.gd` must pass, then the full gate

## Constraints
- Expected size: ~80 changed lines across 4 files. If it's much bigger, stop and report.
- Use static types. Don't touch: `sim/`, `game/run/`, `game/main.gd`
