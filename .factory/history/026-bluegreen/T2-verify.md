Verdict: PASS

## AC check
- AC2: ✅ `test_rollback_after_switch`: rho is back to exactly 400/600 on the very tick the rollback applies (tick 71, snapshot asserts pre-forward-loop mu), op dropped, `phase == "rolled_back"`, cash delta back to 100/600 same tick. `test_rollback_during_boot` covers the never-applied case (rho never leaves 400/600, refund lands tick 6). Both would fail if the switch-back or refund slipped a tick, was missing, or double-refunded — assertions are hand-computed and discriminating (rho 400/600 vs 400*0.7/600; burn 100 vs 200 vs 0), not tautological. `test_rollback_after_retire_is_log_only` proves the no-live-target path: action_log +1, rho and burn unchanged, no crash.

## Findings (FAIL only if at least one is blocking)
- None blocking. Verified independently:
  - `sim/release.gd:35-39`: undo math holds — undo multiplier = 1/(1+ r/(1−r)) = 1−r, exact inverse of `apply_to`'s 1/(1−r).
  - `sim/operations/blue_green.gd:62`: only non-done post-switch phase is "switched" (retire sets `in_rotation`+`done` together at :53-55), so the guard covers the packet's "switched or later but not done".
  - `sim/simulator.gd:79-88`: dispatch matches packet — first live BlueGreenDeploy on the node, `break`, `return null` either way; `action_log.append` at :52 happens before dispatch so log-only rollbacks stay replay-safe. Two rollbacks in one pending batch are safe: the second sees `done == true` and skips, so no double refund; `on_cancelled` (blue_green.gd:79-82) finds `_charged == 0.0` (set at :67) and the `_node_costs` guard (simulator.gd:107) also protects the node-removed path.
  - Rollback applies in `_apply_actions` before the tick's forward loop and economy block, so mu and billing both flip in the same tick — matches AC2 and the packet's model.
  - Scope: 30 sim lines + 77 test lines, no new files, no `game/` or T1-timing changes; static types held; no RNG; costs only via `charge_running`/`remove_running`, mu only via `apply_release`.
- Tests: `factory test tests/sim/test_blue_green.gd` PASS; `factory gate --item 26 --task 2` PASS (lint, test).
