Verdict: PASS

## AC check
- AC3: ✅ `test_run_follows_the_canvas` — after real drags wire client→app→db, a real click launches, then node move (500,120), zoom 1.5, scroll (40,30): up to 20 dots each satisfy `get_closest_connection_at_point(dot_position(i), 6.0)` non-empty. Non-tautological: without the per-frame `_follow_wires` (run_view.gd:53) paths go stale and dots leave the wire; without the `Clip/Dots` restructure the lookup asserts null. Path source `wire_points` is pinned to the drawn wire by T5's `test_wire_points_match_the_drawn_wire` (same pan/zoom/move scenario).
- AC4: ✅ same test asserts app/db global rects don't intersect while `Metrics` visible, and HUD's global rect intersects neither `graph.get_menu_hbox()` nor `Controls`. HUD anchored right -640..-152 vs Controls -140..0 keeps a 12px gap at any width. PerfProbe moved to (156,56) per packet.

## Checks run
- `factory test tests/game/test_main_flow.gd` — PASS (twice, stable)
- `factory gate --item 89 --task 6` — PASS (lint, test)

## Packet fidelity
- Clip Control (clip_contents, mouse_filter=2) wraps Dots; `$Clip/Dots` lookup updated; edges now {from_id,to_id,rate,key,path}; `_follow_wires` in `start` before `set_edges` and top of `_process`; `_dots.set_edges([])` at length (run_view.gd:63-64). One MultiMeshInstance2D; static types; sim/, addons/, game/build/ untouched; scope ~4 files. New test uses real drags/clicks (PlayerInput) — stricter than the file's older signal-emitting helpers; direct position/zoom/scroll sets are exactly what the packet's Verify prescribed. No leftover debug code; no stale consumers of the old {from,to} edge dicts (dot-layer/perf-probe tests use set_edges' still-supported fallback).

## Findings (FAIL only if at least one is blocking)
- [nit] `tests/game/test_main_flow.gd:241-249`: the two HUD-overlap assertions verify current geometry but wouldn't fail on a revert of the HUD move alone (old top-left 8..488 misses both bottom-left menu hbox and top-right Controls at typical widths). State check matches the packet's prescribed Verify; future overlap would still be caught.

VERDICT: PASS
TASK: T6
BLOCKING: 0
TOP: none
