## Goal
At most one deploy or config deploy per node.
## Read first (only these)
- `sim/simulator.gd` (`queue_action`): where refusals are returned
- `sim/simulator.gd` (`_validate_config_deploy`): the refusal style to copy
- `sim/operations/operation.gd`: `kind`, `node`, `done`
- `tests/sim/test_config_queue.gd`: test style
## Do
- Add `_rollout_reason(id: String) -> String`. It returns "A rollout is already running on this node" when a `_pending` action of kind `deploy` or `config_deploy` targets the node, or a live Operation of those kinds does and is not `done`. Otherwise "".
- Call it in `queue_action` for both kinds.
- For `rollback`, refuse with the same reason while a live rollout runs on the node, unless it is a `BlueGreenDeploy`, which handles its own rollback.
- In `docs/02-core-loop.md`, under "Deploy strategies", add one sentence: a node runs one rollout at a time.
## Verify
- In `tests/sim/test_config_queue.gd`: `test_second_rollout_is_refused` (two rolling deploys queued in one tick on 4 apps: the second is refused, and the pool never drops below 0); `test_big_bang_during_a_canary_is_refused`; `test_rollout_allowed_after_the_last_one_ends`; `test_other_nodes_are_not_blocked`.
- Rollback and blue-green tests must stay green.
## Constraints
- Expected size: ~30 changed lines plus tests. Don't touch `sim/operations/` or `game/`.
