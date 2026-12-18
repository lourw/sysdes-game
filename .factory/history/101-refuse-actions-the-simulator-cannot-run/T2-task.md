## Goal
A refused action gives a reason at once instead of vanishing.
## Read first (only these)
- `sim/simulator.gd` (`queue_action`): entry point
- `sim/simulator.gd` (`_make_operation`): the kinds and strategies that exist
- `tests/sim/test_rollback.gd` (`test_rollback_after_remove_is_log_only`): expects the old behavior
- `tests/sim/test_config_queue.gd`: test style
## Do
- In `queue_action`, refuse a kind outside `add_app`, `remove`, `deploy`, `config_deploy`, `halt_deploy`, `rollback` with "Unknown action"; a node that isn't in the live design with "Unknown node"; and a `deploy` strategy outside `rolling`, `big_bang`, `blue_green`, `canary` with "Unknown strategy".
- Keep log-only behavior for a rollback with nothing landed and a halt with no canary.
- Change the old remove-then-rollback test to expect "Unknown node". Update the comment on `queue_action`.
## Verify
- In `tests/sim/test_config_queue.gd`: `test_unknown_kind_is_refused`, `test_unknown_node_is_refused`, `test_unknown_strategy_is_refused`. Each checks the reason, steps once, and checks `action_log` is empty.
- The replay tests must stay green: a replayed log is accepted exactly as the first time.
## Constraints
- Expected size: ~25 changed lines plus tests. Don't touch `game/`.
