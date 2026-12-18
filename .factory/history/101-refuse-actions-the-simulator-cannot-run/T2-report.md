Status: done
Gate: PASS (lint, test)
## Changed
- `sim/simulator.gd`: `queue_action` now validates every action at queue time — a kind outside `add_app`/`remove`/`deploy`/`config_deploy`/`halt_deploy`/`rollback` returns "Unknown action" (`_action_reason`), a node not in the live design returns "Unknown node" (`_node_reason`; config_deploy keeps its own existing check inside `_validate_config_deploy`), and a `deploy` strategy outside `rolling`/`big_bang`/`blue_green`/`canary` returns "Unknown strategy" (`_strategy_reason`). Refused actions never reach `_pending`, so they never reach `action_log`. Updated the `queue_action` comment to describe the general rule. Log-only behavior kept for rollback-with-nothing-landed and halt-with-no-canary (those nodes exist; `_make_operation` still returns null).
- `tests/sim/test_rollback.gd`: `test_rollback_after_remove_is_log_only` → `test_rollback_after_remove_is_refused` (packet): rollback on a removed node now returns "Unknown node" and action_log stays at 2.
- `tests/sim/test_remove_operation.gd`: `test_remove_unknown_node_is_log_only` → `test_remove_unknown_node_is_refused`: this test asserted the old log-only-on-unknown-node policy the packet's rule replaces; the packet did not list it but AC2 contradicts it.
- `tests/sim/test_config_queue.gd`: added the three packet tests.

## Tests
- `test_unknown_kind_is_refused` in `tests/sim/test_config_queue.gd`: kind "shrink" returns "Unknown action", steps once, action_log empty.
- `test_unknown_node_is_refused` in `tests/sim/test_config_queue.gd`: `add_app` and `remove` on a node outside the design return "Unknown node", step once, action_log empty.
- `test_unknown_strategy_is_refused` in `tests/sim/test_config_queue.gd`: deploy strategy "yolo" returns "Unknown strategy", step once, action_log empty.
- `test_replayed_action_log_is_identical` (test_simulator.gd) and `test_same_design_object_replays_identically` (test_remove_operation.gd) stay green in the full gate: every logged action was accepted at queue time the first time, so replays accept it identically.

## Follow-ups
- The packet listed only the test_rollback.gd change but did not notice `test_remove_unknown_node_is_log_only`, whose expectation the new AC2 rule directly contradicts; I updated it to expect "Unknown node". If the owner wants log-only removes on unknown nodes instead, that is a doc decision.
- Node validation checks `_design.nodes` (the live design), matching `_validate_config_deploy`'s existing "Unknown node" check. `add_app` therefore targets an existing design node (as run_view.gd's "+ server" click already does); provisioning a brand-new node id is not a thing yet.
