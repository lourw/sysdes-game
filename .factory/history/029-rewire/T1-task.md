## Goal
Make `Simulator.queue_action` accept a new action kind `config_deploy` and validate it against the current design *at queue time*: an invalid graph is refused with a reason (AC2). Refused actions are not queued and never reach `action_log` (replay determinism). No operation is created yet — accepted actions stay log-only until T3, that is expected.

## Action shape (fixed by this packet; later tasks rely on it)
```
{"kind": "config_deploy", "node": "app",          # node whose pool rolls
 "strategy": "rolling" | "big_bang", "batch": 1,
 "add_edges": [["app","cache"],["cache","db"]],
 "remove_edges": [["app","db"]],
 "set_config": {"cache": {"pattern": "read-through"}}}
```

## Read first (only these; use the line ranges)
- `sim/simulator.gd:45-57`: `queue_action` / `_apply_actions` — the function you change.
- `sim/simulator.gd:60-97`: `_make_operation` — existing action shapes; `config_deploy` is NOT handled there (leave it).
- `sim/design.gd:28-53`: `add_edge` returns "" or the refusal reason; `remove_edge` is void — check existence yourself.
- `sim/design.gd:108-110`: `duplicate_design()` — validate on a copy so the live design is untouched.
- `tests/sim/test_rolling_deploy.gd:1-23`: `LEVEL` const and design-builder test style to copy.

## Do
- Change `queue_action(action: Dictionary)` to return `String`: "" when accepted, the refusal reason otherwise. Non-`config_deploy` kinds always return "" (return value may be ignored by callers — `game/run/run_view.gd:107` keeps compiling unchanged).
- Add `func _validate_config_deploy(action: Dictionary) -> String` in `sim/simulator.gd`, checking in this exact order:
  1. `strategy` is `"rolling"` or `"big_bang"` → else `"Strategy not supported for config deploys"` (DECIDED: blue_green/canary cannot split a graph fact across two pools, so config deploys refuse them).
  2. `action["node"]` is in `_design.nodes` → else `"Unknown node"`.
  3. every pair in `remove_edges` matches an existing `_design.edges` entry → else `"Unknown edge"`.
  4. build `_design.duplicate_design()`, apply the removals, then each `add_edge`; return the first non-"" reason (this propagates `"Cycle"`, `"Only one primary database can take writes"`, `"Self loop"`, ...). Removals before additions so edge replacements validate. Extract this as `func _config_change_reason(add_edges: Array, remove_edges: Array) -> String` — T2 calls it to apply atomically.
  5. every node id in `set_config` is in `_design.nodes` → else `"Unknown node"`.
  Return "" if all pass.
- In `queue_action`: when `kind == "config_deploy"`, validate first; on a non-"" reason return it without appending. Update its docstring (reason returned, refused actions not logged).

## Verify
- New file `tests/sim/test_config_queue.gd` (GUT, hand-computed, copy the LEVEL/design helpers from `tests/sim/test_rolling_deploy.gd:5-23`; graph client→app(S,2)→db plus an unwired cache S):
  - `test_valid_rewire_accepted`: the Action-shape rewire → `queue_action` returns ""; after one `step()` the action is in `action_log` and `sim.operations.is_empty()` (log-only until T3).
  - `test_cycle_refused`: `add_edges [["db","client"]]` → returns `"Cycle"`; after a `step()` `action_log` is empty and the snapshot still shows edge `"app>db"` and not `"db>client"` (design untouched).
  - `test_unknown_edge_refused`: removal `["cache","db"]` (unwired) → `"Unknown edge"`.
  - `test_bad_strategy_refused`: `"canary"` → `"Strategy not supported for config deploys"`.
  - `test_unknown_config_node_refused`: `set_config {"nope": {...}}` → `"Unknown node"`.
  - `test_other_kinds_return_empty`: the existing `add_app` queue returns "".
- `factory test tests/sim/test_config_queue.gd`, then `make test` and `make lint` (or `factory gate`).

## Constraints
- Expected size: ~45 changed lines in `sim/simulator.gd` + ~60-line new test file. Much bigger → stop and report.
- `sim/` stays pure (`RefCounted` only); static types everywhere.
- No new `class_name`, no new `res://` script besides the test → no `.uid` handling needed beyond the test file if Godot writes one (commit any `.uid` Godot creates).
- Do not touch: `game/`, `sim/design.gd`, `_make_operation`.

## Out of scope
- The `ConfigDeploy` operation and rollout timing (T3). `apply_config_changes` (T2). UI buttons. Validating `set_config` *values* (e.g. unknown pattern strings fall back to cache-aside in `CacheSim` already).
