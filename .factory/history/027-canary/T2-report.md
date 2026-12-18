Status: done
Gate: PASS (lint, test)
## Changed
- `sim/operations/halt_deploy.gd` (new + .uid): `HaltDeploy extends Operation`, one-tick like RemoveOperation; `start()` finds a live `CanaryDeploy` on the node and calls its `halt(sim)`, then `done = true`. No live canary → log-only no-op.
- `sim/operations/canary.gd`: added `halt(sim)` — `set_mu_value(node, _mu_old)` (packet's `set_mu` shorthand; T1's accessor is `set_mu_value`), `phase = "halted"`, `progress = 0.0`, `done = true`; comment cites docs/02:130-132 and the no-un-billing rationale.
- `sim/simulator.gd`: `_make_operation` routes `kind == "halt_deploy"` to `HaltDeploy.new(id)` when the node exists.
- `docs/03-simulation-model.md`: Canary row extended with "a player halt_deploy restores the old mu the same tick".
- `tests/sim/test_canary_deploy.gd`: three new tests reusing LEVEL/`_two_server_app` and the 0.3 release.
## Tests
- `test_halt_at_5_percent_returns_to_old`: halting at tick 2 (5% stage, rho 280/429) drops both ops, rho back to exactly 400/600 and stays there through tick 10 (release never lands); burn stays 100/600 per tick (cash 1000 − 11·100/600); action_log has 2 entries at ticks 1 and 2.
- `test_halt_at_25_percent_returns_to_old`: halting at tick 71 inside stage 25 (rho 56/93) restores rho 400/600 the same tick; operations empty.
- `test_halt_after_done_is_log_only`: halting at tick 132 after the release landed keeps rho 400·0.7/600, operations empty, action_log 2 entries.
- `factory test tests/sim/test_canary_deploy.gd`: 4/4 pass; `factory gate --item 27 --task 2`: PASS (lint, test).
## Follow-ups
- Total diff ~95 lines vs the packet's ~60 estimate; the excess is test comments plus the extra assertions the packet asked for (cash, action_log ticks, rho re-check at tick 10). No scope creep.
- Godot generated `halt_deploy.gd.uid`; it is in the worktree for the scheduler's commit (I don't commit).
