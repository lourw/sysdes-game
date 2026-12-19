## Goal
Nodes now survive Retry, so they still carry the finished run's metrics label, health tint and live server count. Return them to their build-mode look.

## Read first (only these; use the line ranges)
- `game/build/component_node.gd:40-101`: `show_metrics`, `set_running`, `set_locked`, `set_count`
- `game/build/build_view.gd` (`set_locked`): loop over ComponentNodes to copy
- `game/main.gd` (`_on_retry_pressed`): the caller
- `tests/game/test_hud.gd:30-60`: how show_metrics is tested
- `tests/game/test_run_input.gd` (`test_clicking_retry_keeps_the_design`): the real-input flow to copy

## Do
- Add `clear_metrics() -> void` to ComponentNode: set `self_modulate` to `Color.WHITE`; hide `_metrics_label` if it exists; set the count label back with `set_count(_count)`. `_count` is the build-mode count, which show_metrics never changes.
- In `show_metrics`, set `_metrics_label.visible = true` so the next run shows it again.
- Add `clear_metrics() -> void` to BuildView: call it on every ComponentNode child of `_graph`.
- Call `_build.clear_metrics()` in Main's `_on_retry_pressed`. Don't call it when the run ends: the result screen must keep showing metrics.

## Verify
- Add test `test_retry_clears_run_metrics` in `tests/game/test_run_input.gd`: wire client -> app -> db with drags, run a 3-tick level, and wait for "result". Call `show_metrics({"rho": 0.97, "healthy": true, "servers": 3})` on the app node so the stale state is certain, then really click Retry. Assert every node has `self_modulate == Color.WHITE` and no visible `Metrics` label, and the app's `CountRow/Count` reads "1". Click Launch again, wait until the app's `Metrics` label is visible (bounded loop), and assert that it is.
- `factory test tests/game/test_run_input.gd` must pass, then the full gate

## Constraints
- Expected size: ~60 changed lines across 4 files. If it's much bigger, stop and report.
- Use static types.
- Don't touch: `sim/`, `game/run/`

## Out of scope
- Changing what metrics are shown during a run or on the result screen
