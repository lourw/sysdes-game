## Goal
GraphEdit only sees the Space key while it has keyboard focus. Give it focus when the view opens and after each palette press.

## Read first (only these; use the line ranges)
- `game/build/build_view.gd:21-45`: `_ready` (ends at line 45 with `add_child(_status_timer)`)
- `game/build/build_view.gd:102-103`: `_on_palette_pressed`, runs when an Add button is pressed
- `tests/game/test_build_view.gd:5`: the `PlayerInput` preload; `:8-24`: `_view()` and `_canvas()` helpers; `:52-70`: `test_dragging_between_ports_draws_a_wire`, the style to follow
- `tests/helpers/player_input.gd`: what the helper does (`click_control`, `drag`, `press_key` push real events through `viewport.push_input(event, true)`)

## Do
- First add the test below and see it fail.
- At the end of `_ready` (after `add_child(_status_timer)`, line 45), call `_graph.grab_focus.call_deferred()`.
- In `_on_palette_pressed`, call `_graph.grab_focus()` after `add_component(type)`.

## Verify
- Add test `test_space_drag_moves_the_canvas_without_a_click_first` in `tests/game/test_build_view.gd` (append at the end of the file):
  - Create the view and await 3 frames.
  - No `PlayerInput` helper covers "Space held across a drag" (`press_key` releases at once and `drag` sends no keys), so push the same real events yourself through `get_viewport().push_input(event, true)` — never emit a signal or call a handler:
    - Space key down, `keycode` and `physical_keycode` both `KEY_SPACE`
    - left press on an empty part of the canvas
    - about 5 motions with `relative` set and `button_mask = MOUSE_BUTTON_MASK_LEFT`
    - left release, then Space up
    - on every mouse event set `position` and `global_position` (and `keycode`/`physical_keycode` = `KEY_SPACE`, so the event itself carries the held Space)
  - Assert `scroll_offset` changed.
  - Click the `db` palette button with `PlayerInput.click_control`, repeat the Space + drag, and assert `scroll_offset` changed again.
- `factory test tests/game/test_build_view.gd` must pass, then the full gate

## Constraints
- Tests perform player actions (clicks, drags, keys) with `tests/helpers/player_input.gd`. Never emit a signal or call a handler in their place.
- Expected size: ~50 changed lines across 2 files. If it's much bigger, stop and report.
- Use static types everywhere.
- Don't touch: `sim/`, `addons/`, `tests/helpers/player_input.gd`, the palette buttons' `focus_mode`

## Assumptions
- DECIDED: the key-held-across-drag events stay inline in the test via `push_input` (as the original packet specified) instead of extending `player_input.gd`, to keep the ~50-line/2-file scope; they are still real input events, so the constraint's intent (no signal emission or handler calls) holds.
- Refs match the factory tip `5cfd91446c50`. A pending editor change adds a Help label to the palette inside `_ready`; anchor to the final line `add_child(_status_timer)`, not to the palette loop.
