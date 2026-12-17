## Goal
Prove that a player's mouse and keyboard can do everything build mode offers.

## Read first (only these)
- `tests/helpers/player_input.gd`
- `tests/game/test_player_input.gd`
- `tests/game/test_build_view.gd`: helpers, and how the drag test finds port positions
- `game/build/build_view.gd` (`_ready`): the palette, Delete and disconnect wiring

## Do
- Add the tests below. Never emit a signal or call a handler to perform the action itself. Await 2 to 3 frames after layout changes and after input.

## Verify
In `tests/game/test_player_input.gd`:
- `test_clicking_the_palette_adds_a_component`: click "Add app"; the design has `app_1`.
- `test_clicking_plus_raises_the_count`: click an app's `CountRow/Plus`; its design count is 2.
- `test_dragging_a_wire_off_its_port_unplugs_it`: wire a client to an lb with `drag` and assert the wire exists, then drag from the lb's input port to empty canvas, and assert that the design and the canvas have no wire.
- `test_delete_key_removes_the_selected_component`: click a node's title bar, press `KEY_DELETE`, and assert the design lost it.
- `factory test tests/game/test_player_input.gd` must pass, then the full gate

## Constraints
- Tests perform player actions (clicks, drags, keys) with `tests/helpers/player_input.gd`. Never emit a signal or call a handler in their place.
- Expected size: ~75 changed lines in 1 file. If it's much bigger, stop and report.
- If an action really doesn't work, fix it only if the fix is under 10 lines in `game/build/`. Otherwise report it as blocked.
- Don't touch: `sim/`, `addons/`
