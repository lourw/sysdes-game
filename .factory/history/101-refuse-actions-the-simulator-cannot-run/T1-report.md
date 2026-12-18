Status: done
Gate: PASS (lint, test)
## Changed
- `sim/simulator.gd`: added `_rollout_reason(id)` (busy if a pending or live, not-done `deploy`/`config_deploy` Operation targets the node) and a small `_live_rollout(id)` helper; `queue_action` now refuses `deploy`/`config_deploy` with "A rollout is already running on this node" while one is queued or running on the node, and refuses `rollback` with the same reason while a live rollout runs there unless it is a `BlueGreenDeploy` (which handles its own rollback).
- `docs/02-core-loop.md`: one sentence under "Deploy strategies": a node runs one rollout at a time.
- `tests/sim/test_config_queue.gd`: added `_four_server_app` helper and six tests (four from the packet plus the two rollback-rule tests).
## Tests
- `test_second_rollout_is_refused` in `tests/sim/test_config_queue.gd`: two rolling deploys queued in one tick on 4 apps — the second is refused with the reason, only the first reaches action_log/operations, and the pool never drops below 0 while the roll runs. Failed before the fix.
- `test_big_bang_during_a_canary_is_refused`: a live (not just pending) rollout blocks the next deploy. Failed before the fix.
- `test_rollout_allowed_after_the_last_one_ends`: after a rolling deploy lands (roll completes, operations empty) the next deploy is accepted.
- `test_other_nodes_are_not_blocked`: simultaneous rolling deploys on app and worker are both accepted and go live side by side.
- `test_rollback_during_a_rolling_deploy_is_refused`: rollback mid-rolling-deploy is refused and never logged. Failed before the fix.
- `test_rollback_during_a_blue_green_is_allowed`: the blue-green exception stays open.
- Full gate (lint + all GUT tests) passes; rollback and blue-green suites stayed green.
## Follow-ups
- Rollback refusal checks only live Operations, not pending actions (a rollback queued in the same tick as a deploy still passes) — this is what the packet specified; widening it would need a doc decision.
