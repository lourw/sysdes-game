Status: done
Gate: PASS (lint, test)
## Changed
- `game/build/component_node.gd`: added `clear_metrics() -> void` (self_modulate back to `Color.WHITE`, hides `_metrics_label` if it exists, `set_count(_count)` restores the build-mode count); `show_metrics` now sets `_metrics_label.visible = true` so a later run shows it again after a clear.
- `game/build/build_view.gd`: added `clear_metrics() -> void` calling it on every ComponentNode child of `_graph`, mirroring the `set_locked` loop.
- `game/main.gd`: `_on_retry_pressed` calls `_build.clear_metrics()`; not called in `_finish`, so the result screen keeps showing metrics.
- `tests/game/test_run_input.gd`: added `test_retry_clears_run_metrics`.
## Tests
- `test_retry_clears_run_metrics` in `tests/game/test_run_input.gd`: wires client -> app -> db with real drags, runs a 3-tick level, forces the stale look with `show_metrics({"rho": 0.97, "healthy": true, "servers": 3})` on the app node, really clicks Retry, then asserts every node is `Color.WHITE` with no visible `Metrics` label and the app's `CountRow/Count` reads "1"; clicks Launch again and asserts the app's `Metrics` label becomes visible again (bounded loop). Saw it fail before the fix (tints, visible labels, count "3"); passes after.
## Follow-ups
- None.
