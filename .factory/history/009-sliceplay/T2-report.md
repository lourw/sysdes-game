Status: done
Gate: PASS (lint, test)
## Changed
- `game/main.gd`: `_has_path` now BFS's from *every* node of `from_type` and succeeds on reaching *any* `to_type` node, instead of pinning start/goal to the first node of each type (blocking finding: a path to a second db / from a second client left Launch permanently disabled). Also guarded the final-cash read in `_finish` against an empty `_snapshots` (nit: unreachable index crash). File is now 103 lines (was 106; still over the ~80 target, see follow-ups).
- `game/build/build_view.gd`: fixed the stale `reset_canvas` comment that claimed the caller re-adds the client (nit; behavior "Retry returns to an empty canvas" is correct and unchanged).
- `tests/game/test_main_flow.gd`: added `test_launch_checks_every_client_and_db`; strengthened `test_run_ends_in_result` to launch with a client→app→db design and assert the run screen draws exactly the player's three design nodes.
## Tests
- `test_launch_checks_every_client_and_db` in `tests/game/test_main_flow.gd`: wiring client_1→db_2 (db_1 unconnected) opens Launch, cutting it closes Launch, then wiring client_2→db_1 (client_1 unwired) opens again. Verified red against the old first-node-pinned `_has_path` (2 failures at lines 65/70) before the fix.
- `test_run_ends_in_result` in `tests/game/test_main_flow.gd`: now also proves the run executes the player's design (run view's spawned widgets == the 3 design nodes), addressing the "design passthrough untested" nit.
## Follow-ups
- `game/main.gd` is 103 lines vs the packet's ~80; the excess is the helper state/labels the findings marked in scope (design_changed, reset_canvas, finished wiring). Further shrinking would mean restructuring, out of scope for this fix.
