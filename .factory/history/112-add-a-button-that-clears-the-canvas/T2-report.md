Status: done
Gate: PASS (lint, test)
## Changed
- `game/build/build_view.gd`: `_ready` adds a "Clear" Button (tooltip "Clear the canvas and start over") to `_graph.get_menu_hbox()` in `_clear_button`, and a ConfirmationDialog child in `_clear_dialog` (dialog_text "Clear the canvas? This removes every component and wire.", OK text "Clear"). Pressing Clear calls `popup_centered()`; `confirmed` calls `clear_canvas()`; confirmed and canceled both call `_graph.grab_focus()` so Space + drag keeps panning. `set_locked` sets `_clear_button.visible = not locked`. Main's separator + Launch, appended in Main._ready (after child _ready), stay last in the toolbar.
- `tests/game/test_run_input.gd`: three real-click tests per the packet.
- `tests/helpers/player_input.gd`: `click_control` now resolves controls inside an embedded window (dialogs): the dialog is its own viewport but only receives input through its embedder, and a child's global rect omits the window position, so the helper walks up from the window adding `window.position` until it reaches the root viewport. No behavior change for controls in the root viewport (all existing callers); `test_player_input.gd` passes.
- `docs/05-mvp-scope.md`: "clear canvas" added to the graph editor list (UI row).
- `docs/06-player-experience.md`: bullet under MVP editor features: Clear wipes the canvas back to a single client, build mode only, after a confirmation.

## Tests
- `test_clicking_clear_and_confirming_empties_the_canvas` in `tests/game/test_run_input.gd`: real clicks (Clear → dialog visible → OK) leave only `client_1` on canvas and in the Design, no edges, Launch disabled.
- `test_cancelling_clear_keeps_the_design` in `tests/game/test_run_input.gd`: real click on Cancel closes the dialog, `to_dict()` equals the pre-click copy, wire still drawn, Launch stays enabled.
- `test_clear_is_hidden_outside_build_mode` in `tests/game/test_run_input.gd`: Clear visible in build, hidden during a run and on the result screen, visible again after Retry.
- `factory test tests/game/test_main_flow.gd` (toolbar-order and HUD tests) and `factory test tests/game/test_player_input.gd` pass; full `factory gate --item 112 --task 2` PASS.

## Follow-ups
- The packet's claim that `click_control` already works on dialog buttons was false on this engine build; I fixed the helper (5th file, +10 lines) rather than duplicating coordinate math in each test. Alternative: revert the helper and compute coordinates in the tests.
- On this Godot build `AcceptDialog.canceled` emits zero arguments (not `pressed_button: Button` as in the docs); `_on_clear_canceled` is written accordingly.
- Total diff is ~103 lines across 5 files vs the packet's ~80/4 — the excess is the helper fix plus test breadth, not scope creep.
