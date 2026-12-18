Verdict: PASS

## AC check
- AC3: ✅ test_wire_points_match_the_drawn_wire (tests/game/test_build_view.gd:306) wires client→db with a real PlayerInput.drag, then moves db to (500,120), sets zoom 1.5 and scroll_offset (40,30), and asserts the first/middle/last points of view.wire_points lie within 6px of the drawn wire via graph.get_closest_connection_at_point. The test is not tautological: any wrong coordinate space in wire_points (global instead of canvas-relative, or an extra zoom multiply) shifts the returned points by the scroll/zoom delta — far more than 6px — so get_closest_connection_at_point returns empty and the assert fails. It would also fail if wire_points ignored live node transforms (db moved after wiring). Traffic dots themselves are out of T2's packet scope (game/run/ is off-limits); T2's contract — the overlay can find nodes and get the drawn wire — is proven.

## Verification run
- `factory test tests/game/test_build_view.gd`: PASS (5s)
- `factory gate --item 89 --task 2`: PASS (lint, test)

## Findings
- [nit] `game/build/build_view.gd:169`: wire_points returns a computed line even when no connection exists between from_id and to_id (only null-node cases return empty). Scenario: run overlay asks for wire_points("db_1","client_1") before/without that edge → gets a plausible-looking curve that is not drawn. Packet didn't specify this case; only matters if T3 queries non-edges. Fix (optional): return empty when the graph has no such connection.

## Notes
- Diff is confined to the two allowed files, matches the packet's prescribed mapping (affine_inverse of graph global transform composed with node global transform, port 0, no extra zoom) and the prescribed test steps verbatim. ~62 added lines vs ~45 expected — same ballpark, mostly comments; not scope creep. Static types used throughout; no signal-emit or handler-call shortcuts in the test.
