Status: done
Gate: PASS (lint, test)
## Changed
- `tests/game/test_run_input.gd`: added `test_clicking_retry_keeps_the_design` (real-input regression test, seen failing before the fix)
- `game/main.gd`: `_on_retry_pressed` no longer calls `_build.reset_canvas()`; keeps hiding the result and `_set_state("build")`
- `game/build/build_view.gd`: deleted `reset_canvas` and its comment (main.gd was its only caller)
- `tests/game/test_main_flow.gd`: replaced `test_retry_resets_the_canvas` (asserted the bug) with `test_retry_keeps_the_design`; fixed the header comment that said Retry empties the canvas
- `docs/02-core-loop.md` ("Failing"): level restarts from the brief with the design kept in build mode; live in-run changes not kept; Retry the same after a pass
- `docs/open-questions.md`: Failing answer is now "Restart from the brief, keeping the design"
- `docs/01-game-goal.md`: Fail bullet notes the design is kept
## Tests
- `test_clicking_retry_keeps_the_design` in `tests/game/test_run_input.gd`: real drags wire client -> app -> db, real click on the app's CountRow/Plus raises count to 2, real click on Launch, real click on Retry after the result; asserts `design.to_dict()` is unchanged (nodes, wires, positions, counts), the graph still has 2 connections, and Launch is enabled. Failed before the fix (design came back empty), passes after.
- `test_retry_keeps_the_design` in `tests/game/test_main_flow.gd`: after Retry the state is build, 2 nodes and 1 edge remain, both ComponentNodes are still drawn, the graph has 1 connection, Launch is enabled, result panel hidden.
- `factory test tests/game/test_run_input.gd` PASS; `factory test tests/game/test_main_flow.gd` PASS; full gate PASS (lint, test).
## Follow-ups
- Metrics text, tint and the live server count left on nodes after Retry: out of scope, T2 handles them.
- `Design.clear()` in `sim/design.gd` now has no production caller; left in place per the packet (covered by `tests/sim/test_design.gd:116`).
