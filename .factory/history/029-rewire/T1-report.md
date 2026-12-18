Status: done
Gate: PASS (lint, test)
## Changed
- `sim/simulator.gd`: `queue_action` now returns `String` ("" accepted, refusal reason otherwise); `config_deploy` actions are validated at queue time and refused actions are not appended to `_pending` (never reach `action_log`). Added `_validate_config_deploy` (strategy → node → remove_edges existence → graph change on a `duplicate_design()` copy → set_config node ids, in that order) and `_config_change_reason(add_edges, remove_edges)` (removals before additions on a copy, first non-"" reason propagated) for T2 to reuse. `_make_operation`, `sim/design.gd`, `game/` untouched.
- `tests/sim/test_config_queue.gd` (+ `.uid` Godot wrote): new GUT suite.

## Tests
- `test_valid_rewire_accepted`: the Action-shape rewire returns ""; after one `step()` it is in `action_log` and `sim.operations` is empty (log-only until T3).
- `test_cycle_refused`: `add_edges [["db","client"]]` → `"Cycle"`; after `step()` `action_log` is empty and the snapshot still shows `"app>db"`, not `"db>client"` (live design untouched).
- `test_unknown_edge_refused`: removal `["cache","db"]` (unwired) → `"Unknown edge"`.
- `test_bad_strategy_refused`: `"canary"` → `"Strategy not supported for config deploys"`.
- `test_unknown_config_node_refused`: `set_config {"nope": ...}` → `"Unknown node"`.
- `test_other_kinds_return_empty`: existing `add_app` queue returns "" (callers ignoring the return value keep compiling).

## Follow-ups
- None; test file is ~84 lines vs the ~60 estimate (extra doc comments only).
