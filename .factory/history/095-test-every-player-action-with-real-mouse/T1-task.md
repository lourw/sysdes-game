## Goal
Make a real click, drag or key press a one-line call in tests.

## Read first (only these)
- `tests/game/test_build_view.gd` (`test_dragging_between_ports_draws_a_wire`): the event code to move into the helper

## Do
- Add `tests/helpers/player_input.gd`, extending `RefCounted`, with static functions. Tests load it with `preload`; don't give it a `class_name`.
  - `click(viewport: Viewport, at: Vector2) -> void`: motion, then left press and release.
  - `click_control(control: Control) -> void`: clicks the center of its global rect through its viewport.
  - `drag(viewport: Viewport, from: Vector2, to: Vector2) -> void`: press, 10 motions, release, as in the existing test.
  - `press_key(viewport: Viewport, key: Key) -> void`: sets `keycode` and `physical_keycode`, down then up.
- Every event goes through `viewport.push_input(event, true)` with both `position` and `global_position` set.
- Make the existing drag test use `drag`.

## Verify
- Add `tests/game/test_player_input.gd` with test `test_click_control_presses_a_button`: a plain Button that counts its `pressed` signal gets exactly one press. A disabled Button gets none.
- `factory test tests/game/test_player_input.gd` and `factory test tests/game/test_build_view.gd` must pass, then the full gate

## Constraints
- Expected size: ~80 changed lines across 3 files plus new `.uid` files. If it's much bigger, stop and report.
- Use static types. Don't touch: `sim/`, `game/`, `addons/`
