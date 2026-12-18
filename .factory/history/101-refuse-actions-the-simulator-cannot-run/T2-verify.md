Verdict: PASS

## AC check
- AC2: ✅ `test_unknown_kind_is_refused` / `test_unknown_node_is_refused` / `test_unknown_strategy_is_refused` in tests/sim/test_config_queue.gd:151-179 each assert the exact reason ("Unknown action", "Unknown node", "Unknown strategy"), step once, and assert `action_log.is_empty()`. Non-tautological: dropping any of `_action_reason`/`_node_reason`/`_strategy_reason` (sim/simulator.gd:109-131) makes the reason assert fail and the action reach the log.

Supporting checks from the packet:
- Log-only rollback with nothing landed kept: `test_rollback_is_log_only_when_nothing_landed` still green; halt tests (tests/sim/test_canary_deploy.gd) untouched and green.
- Remove-then-rollback now expects "Unknown node": `test_remove_after_remove_is_refused` (renamed) in tests/sim/test_rollback.gd:80-98 and `test_remove_unknown_node_is_refused` in tests/sim/test_remove_operation.gd:76.
- Replay stays green: `test_replayed_action_log_is_identical` (tests/sim/test_simulator.gd:201) passes in the full gate; it would fail if a replayed log entry were refused at queue.
- Constraint "don't touch game/": commit stat touches only sim/simulator.gd + 3 test files. game/run/run_view.gd:129 only queues `add_app` on canvas design nodes, which exist, so no game breakage.
- `factory gate --item 101 --task 2`: PASS (lint, test). Focused `factory test` on the three changed test files: PASS.

## Findings
- [nit] `sim/simulator.gd:83-94`: the `if kind == "config_deploy"` / `if kind != "config_deploy"` double-branch works but reads awkwardly; an if/else (or validating the node inside each kind's own branch) would make the one validation pass per kind obvious. Behavior is correct as is.

Notes: kind list and strategy list in `_action_reason`/`_strategy_reason` match the packet's six kinds and four strategies exactly; refusal strings match verbatim; queue_action's doc comment was updated as asked; sim/ purity and static typing hold (lint passes). Diff is ~41 changed sim lines vs the ~25 estimate, but the excess is doc comments on the three helpers — within spirit.
