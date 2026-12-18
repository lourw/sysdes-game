Status: done
Gate: PASS (lint, test)
## Changed
- `sim/release.gd`: `undo() -> Release` returning `Release.new("undo:" + name, -r / (1 - r))`; applying it multiplies mu by `1 - r`, exactly reversing `apply_to` (verified: 1/(1−(−r/(1−r))) = 1−r).
- `sim/operations/blue_green.gd`: `rollback(sim) -> void` — if phase `"switched"`, `sim.apply_release(node, _release.undo())` switches traffic back to the old release this tick (AC2); refunds `_charged` once via `remove_running` and zeroes it (so `on_cancelled` double-refunds nothing); sets phase `"rolled_back"`, `done = true`. Before the switch the release was never applied, so it only refunds and cancels.
- `sim/simulator.gd` `_make_operation`: `elif kind == "rollback"` branch — first live (not-done) `BlueGreenDeploy` on the node gets `rollback(self)`; always returns null, so unknown/retired targets are log-only (action still lands in `action_log`, replay-safe).
- `tests/sim/test_blue_green.gd`: three new tests, T1's LEVEL/`_two_server_app()`/numbers.
## Tests
- `test_rollback_after_switch`: queues rollback at tick 70 (post-switch, pre-retire); tick 71 snapshot has rho back at 400/600 in that single tick (AC2), `operations` empty, phase `"rolled_back"`, cash delta 70→71 is 100/600 (green refunded); steps to tick 100 proving 1× burn and old-pool rho persist (no retire, no double refund).
- `test_rollback_during_boot`: rollback at tick 5 → tick 6 op gone, phase `"rolled_back"`, rho stays 400/600 through tick 70, burn back to 100/600.
- `test_rollback_after_retire_is_log_only`: rollback after tick 97 → `action_log` +1, rho stays 400.0*0.7/600.0, cash delta unchanged at 100/600, no crash.
- Focused run PASS; `factory gate --item 26 --task 2` PASS (lint, test).
## Follow-ups
- None. Out-of-scope items (rolling/big-bang rollback, rollback-as-deploy, bad-release error rates, UI) untouched per packet.
