Verdict: PASS

## AC check
- AC1: ✅ `test_clicking_retry_keeps_the_design` (tests/game/test_run_input.gd:121) is a real regression test: real drags wire client→app→db, real click on CountRow/Plus raises count to 2, real `PlayerInput.click_control` on Launch then on Retry. It compares `m._build.design.to_dict()` (deep dict incl. node positions and counts, sim/design.gd:109) against a deep-copied pre-run snapshot, asserts 2 graph connections, and `m._launch.disabled == false`. Pre-fix, `_on_retry_pressed` called `reset_canvas()` → `design.clear()` + freed ComponentNodes, so every one of those asserts would fail — not tautological. `test_retry_keeps_the_design` (tests/game/test_main_flow.gd:148) covers 2 nodes / 1 edge / both drawn / result hidden.

## Evidence
- `factory test tests/game/test_run_input.gd` → PASS; `factory test tests/game/test_main_flow.gd` → PASS (fresh runs).
- `factory gate --item 111 --task 1` → PASS (lint, test).
- Packet conformance: `reset_canvas` removed with zero remaining callers (rg); `main.gd:108-110` keeps only `_result.visible = false` + `_set_state("build")`, which re-checks Launch via `_on_design_changed`; `Design.clear()` kept in sim/design.gd and still exercised by tests/sim/test_design.gd:116. Docs updated in all three files as specified (02-core-loop says live changes not kept and Retry same after a pass). Diff is 44/-21 across exactly the 7 packet files; `sim/` and `game/design_store.gd` untouched. No debug code left.

## Findings
- [nit] `tests/game/test_main_flow.gd:157`: Retry driven by `pressed.emit()`, not a real click. Acceptable — the packet prescribed this exact test shape and AC1's real-input requirement is met by test_run_input.gd; existing tests use the same pattern.

Nothing blocking; behavior, tests, docs and scope all match the packet.
