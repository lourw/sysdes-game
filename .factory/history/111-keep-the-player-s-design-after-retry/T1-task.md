## Goal
Retry must stop erasing the player's design. Write the failing regression test first, then fix it, and update the docs that state the old rule.

## Read first (only these; use the line ranges)
- `game/main.gd:108-127`: `_on_retry_pressed`, `_on_design_changed`, `_set_state`
- `game/build/build_view.gd:133-140`: `reset_canvas`, used only by Retry; its body now calls `design.clear()` (which bumps the version so the neighbor caches drop)
- `tests/game/test_run_input.gd:24-118`: helpers `_graph`, `_place`, `_wire`, and the real-click Retry test to extend
- `tests/game/test_main_flow.gd:1-4`: header comment stating the old behavior
- `tests/game/test_main_flow.gd:148-166`: `test_retry_resets_the_canvas`, which asserts the bug
- `docs/02-core-loop.md:41-42`, `docs/open-questions.md:46`, `docs/01-game-goal.md:58`: the old rule

## Do
- Add the regression test under Verify and see it fail.
- In `_on_retry_pressed` (`game/main.gd:108-111`), remove the `_build.reset_canvas()` call. Keep hiding the result and `_set_state("build")`, which unlocks the canvas and re-checks Launch.
- Delete `reset_canvas` and its comment (`game/build/build_view.gd:133-140`); `main.gd:109` is its only caller. Leave `Design.clear()` in `sim/design.gd` in place even though its only production caller disappears — it is covered by `tests/sim/test_design.gd:116`.
- In `tests/game/test_main_flow.gd`, replace `test_retry_resets_the_canvas` with `test_retry_keeps_the_design`: after Retry the state is build, there are 2 nodes and 1 edge, both ComponentNodes are still drawn, `_graph(m).get_connection_list().size()` is 1, Launch is enabled and the result panel is hidden. Fix the header comment (line 4 says Retry empties the canvas).
- `docs/02-core-loop.md` "Failing" (41-42): say the level restarts from the brief with the player's design kept on the canvas in build mode, so they can fix what broke and launch again. Say live changes made during the run are not kept, and Retry works the same after a pass.
- `docs/open-questions.md:46`: change the answer to "Restart from the brief, keeping the design".
- `docs/01-game-goal.md:58`: add that the design is kept.

## Verify
- Add test `test_clicking_retry_keeps_the_design` in `tests/game/test_run_input.gd`: wire client -> app -> db with `_place` and `_wire` exactly as in `test_clicking_add_server_queues_it` (setup lines 79-88), set `m.level["length"] = 3`, click the app's `CountRow/Plus` (`m._build.component(app).get_node("CountRow/Plus") as Button`) with `PlayerInput.click_control` so its count is 2, store `m._build.design.to_dict().duplicate(true)`, click Launch, wait for state "result" as in `test_clicking_retry_returns_to_build`, click Retry. Assert `m._build.design.to_dict()` equals the stored copy, the graph still has 2 connections, and `m._launch.disabled` is false. (The simulator runs on `design.duplicate_design()` — `sim/simulator.gd:34` — so `_build.design` must come back from the run untouched.)
- `factory test tests/game/test_run_input.gd` and `factory test tests/game/test_main_flow.gd` must pass, then the full gate

## Constraints
- Expected size: ~70 changed lines across 7 files. If it's much bigger, stop and report.
- Use static types. Player actions in the new regression test use `tests/helpers/player_input.gd`.
- Don't touch: `sim/`, `game/design_store.gd`

## Out of scope
- Metrics text, tint and the live server count left on nodes after Retry: T2 handles them
