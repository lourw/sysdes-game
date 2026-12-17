Verdict: PASS

## AC check
- AC2: ✅ `test_run_ends_in_result` asserts Launch opens only with a Client→DB
  path, switches state to `run` with the build screen hidden, and that every
  design node id appears in `RunView._node_widgets` (would fail if `start()`
  got an empty/wrong design). It then drives the run to completion and asserts
  state `result`, panel visible, Verdict in ["Pass","Fail"], non-empty Reason,
  Cash containing "$". `test_retry_resets_the_canvas` presses the actual
  `Result/Panel/Box/Retry` button (missing button → null-crash → fail) and
  asserts return to build, empty nodes/edges, no ComponentNode children,
  Launch disabled again, panel hidden. All three packet-named tests exist.

## Evidence
- `factory test tests/game/test_main_flow.gd`: PASS (5s).
- `factory gate --item 9 --task 2`: PASS (lint, test).
- fix-1's `_has_path` rewrite is correct: BFS seeds every `from_type` node and
  type-checks on pop (`game/main.gd:88-103`); the new
  `test_launch_checks_every_client_and_db` fails against the old first-node
  implementation (wiring db_2 opened nothing), so it is a real regression test.
- `_finish`'s empty-snapshot guard (`game/main.gd:60-63`) is unreachable in
  practice (a finished run always emits ≥1 snapshot before `finished()` is
  polled) but harmless and prevents an index error.
- build_view/run_view additions (`design_changed`, `reset_canvas`,
  `finished()`) are exactly what the packet's Retry/polling needs; no scope
  creep, no debug leftovers in the task diff.

## Findings
- [nit] `game/main.gd` (103 lines) + 21 lines in build_view/run_view: task
  non-test GDScript is ~124 lines vs the packet's "~80" estimate; soft budget,
  no functional impact.

VERDICT: PASS
TASK: T2
BLOCKING: 0
TOP: none
