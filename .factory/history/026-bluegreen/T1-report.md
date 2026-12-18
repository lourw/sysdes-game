Status: done
Gate: PASS (lint, test)
## Changed
- `sim/operations/blue_green.gd` (new): `BlueGreenDeploy extends Operation` — start() reads pool size N via `move_servers(node, 0)` and bills N green servers (`charge_running` per server, accumulated in `_charged`), `_switch_at = tick + ProvisionOperation.TOTAL_TICKS`; at the switch `apply_release` lands in one tick (phase `"switched"`, `_retire_at = tick + RETIRE_TICKS`); at `_retire_at` `remove_running(_charged)`, phase `"in_rotation"`, done. `RETIRE_TICKS := 30` (tunable placeholder). `boot_remaining` = `_switch_at - tick` while booting, -1 after. `on_cancelled` refunds via `remove_running`. (+ `.uid`)
- `sim/simulator.gd`: `_make_operation` deploy branch dispatches `strategy == "blue_green"` to `BlueGreenDeploy` (+2 lines).
- `tests/sim/test_blue_green.gd` (new, + `.uid`): tests with hand-computed numbers.
## Tests
- `test_blue_green_doubles_cost_and_switches_in_one_tick` in `tests/sim/test_blue_green.gd`: fleet cost doubles from tick 1 (cash delta 200/600 vs 100/600), rho stays 400/600 through the boot window (capacity never dips, AC1), rho = 400*0.7/600 exactly one tick after `_switch_at` = 66 (one-tick switch, AC2), cost returns to 100/600 at `_retire_at` = 96 with op done, and total cash = 1000 − (100 + 95×200 + 100)/600.
- `test_blue_green_cancelled_refunds` in `tests/sim/test_blue_green.gd`: node removed mid-deploy → op cancelled, app burn stops entirely (delta 0) with no error; the `remove_running` bucket guard prevents a double refund.
## Follow-ups
- `RETIRE_TICKS = 30` is a code-comment placeholder per the packet; if the owner wants it listed alongside the other tunables, it belongs in docs/03 §9 (doc not touched — behavior matches docs/03:299 as written).
- Rollback (`rollback()` + `"rollback"` action kind) is T2, out of scope here.
