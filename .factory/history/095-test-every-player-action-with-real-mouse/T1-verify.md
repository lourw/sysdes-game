Verdict: PASS

## AC check
- AC1: ✅ `tests/helpers/player_input.gd` is a `RefCounted` helper (no `class_name`) with static `click`, `click_control`, `drag`, `press_key`, all mouse events setting `position` + `global_position` and pushed via `viewport.push_input(event, true)`. `test_dragging_between_ports_draws_a_wire` now calls `PlayerInput.drag(get_viewport(), start, end)` and still asserts the edge is added (log confirms it ran, PASS).

## Evidence
- `factory test tests/game/test_player_input.gd` → PASS (both `test_click_control_presses_a_button` and `test_click_control_skips_a_disabled_button` executed).
- `factory test tests/game/test_build_view.gd` → PASS (`test_dragging_between_ports_draws_a_wire` executed).
- `factory gate --item 95 --task 1` → PASS (lint, test).
- `drag` matches the removed inline sequence exactly (press, 10 lerped motions with `relative` + `MOUSE_BUTTON_MASK_LEFT`, release at `to`).
- Mutation check: a wrong center/viewport in `click_control` yields 0 presses (≠1); double-push yields 2; the disabled-button case fails any helper that fakes `pressed` instead of pushing events. Not tautological.
- Scope: commit touches only `tests/` (120 insertions / 24 deletions across 3 files + 2 `.uid`), no `sim/`, `game/`, `addons/`. Static types throughout; no leftover debug code.
- Note: `press_key` sets no `position`/`global_position` — correct, as Godot's `InputEventKey` has no position property; the packet's blanket wording can only apply to mouse events.

## Findings
- [nit] `tests/game/test_player_input.gd:7`: `_press_counter()` just wraps `var presses: Array[int] = [0]`; inline it for one less indirection.
