Verdict: PASS

## AC check
- AC3: ✅ `test_add_server_queues_action_and_shows_countdown` (tests/game/test_main_flow.gd:100) drives the real scene: launches a run, fetches `AddServer` off the run's app widget (`get_node("AddServer")` fails if `set_running` doesn't create it), emits `pressed`, then waits on `m._run._sim.action_log` and asserts exactly one entry with `kind == "add_app"` and `node == "app_1"` — fails if the click doesn't reach `queue_action` (game/run/run_view.gd:94-95). Countdown: asserts the `Metrics` label contains `"booting "`, which only appears when the snapshot's non-empty `booting` list is rendered (game/build/component_node.gd:51-53); fails if countdown rendering breaks. Lock: emits `connection_request` mid-run and asserts `design.edges.size() == 2` — fails if the `_locked` guard in `_on_connection_request` is removed. Each assertion maps to a breakable behavior; no tautologies in the load-bearing checks.
- Focused test: PASS. Full gate (lint + test): PASS.

## Findings
- [nit] `game/build/component_node.gd:53`: with several servers booting (two quick clicks), only `booting[0]` shows; the packet's "per pending server" reads like each pending server gets a countdown. Scenario: click twice, two entries in the snapshot list, label shows one number. AC says "the boot countdown" (singular), so not blocking. Fix: join entries or show a count.
- [nit] `game/build/build_view.gd:121`: `_on_count_changed` mutates the Design without the `_locked` guard the other mutators got. Unreachable today (build view is hidden during a run and RunView never connects `count_changed`), but the lock is otherwise defense-in-depth; a future caller could bypass it. Fix: early-return when `_locked`.
- [nit] `tests/game/test_main_flow.gd:128`: `assert_gt(label.text.length(), len("booting "))` is always true since the metrics prefix is always longer than 8 chars; the meaningful check is the `assert_string_contains` above. Harmless, droppable.

Reviewed-not-flagged: `_set_state` locks for `result` too (build view hidden then; Retry unlocks — harmless); `queue_action` → `[tick, action]` log format matches the test's `log[0][1]` indexing; `_graph` is assigned in `BuildView._ready` before `main._ready` first calls `set_locked`, so no null path; 4 source files/~46 lines vs the packet's "~50 across 3" is within spirit (the lock was in the Do list).
