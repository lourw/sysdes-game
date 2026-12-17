Verdict: PASS

## AC check
- AC1: ✅ `test_new_components_do_not_overlap` (tests/game/test_build_view.gd:92) adds client/lb/app/db, awaits 3 frames, and asserts every pair's `get_global_rect().intersects()` is false. Rects are the real rendered rects, so this fails if the bug regresses: with `node.position = pos` GraphEdit ignores it and stacks all nodes at the default offset → intersects true. Focused `factory test` passes; full `factory gate` passes (lint, test).
- AC2: ✅ Same test asserts each node's `position_offset` equals `view.design.nodes[id]["position"]` (design stores the same `pos` it assigns). If the fix were reverted, `position_offset` would not match the stored design position and the assertion fails.

## Findings
No blocking findings. Diff is exactly the packet: `position_offset = pos` (game/build/build_view.gd:57), step raised 100.0 → 140.0 (game/build/build_view.gd:52), same `pos` stored in the design; 2 files, 30 lines; `sim/`, `addons/`, `game/run/run_view.gd` untouched; static types used; no leftover debug code.
- [nit] tests/game/test_build_view.gd:105: the pairwise check proves "no overlap at 140.0" but would not by itself catch a regression to a step smaller than the tallest node unless the app node's real height exceeds it; acceptable since AC1 only requires non-overlap after the fix.
