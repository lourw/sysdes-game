Verdict: PASS

## AC check
- AC2: ✅ `test_retry_clears_run_metrics` (tests/game/test_run_input.gd:152) wires client→app→db by drags, runs a 3-tick level, force-calls `show_metrics({rho:0.97, healthy:true, servers:3})` on the app node (guarantees non-white tint — Health.state(0.97,true)="bad"=(0.9,0.45,0.4) — a visible Metrics label, and Count "3"), then really clicks Retry via `PlayerInput.click_control`. Asserts every node is `Color.WHITE`, no visible Metrics label, and app's `CountRow/Count` == "1". Each assertion would fail if the corresponding line in `clear_metrics()` were removed. Bounded 100-frame loop then asserts the Metrics label becomes visible again on a second Launch, which fails without the new `_metrics_label.visible = true` line in `show_metrics`.

## Findings
- None blocking. Diff matches the packet exactly: `clear_metrics()` on ComponentNode (tint→WHITE, hide label guarded for null, `set_count(_count)` restores build count), BuildView loops ComponentNode children of `_graph`, called only in `_on_retry_pressed` — `_finish()` untouched, so the result screen keeps showing metrics. `game/run/` and `sim/` untouched; ~55 added lines across 4 files, within budget. Focused test and full gate (lint+test) pass.
