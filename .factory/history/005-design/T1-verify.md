Verdict: PASS

## AC check
- AC1: ✅ `test_cycle_is_refused` + `test_duplicate_and_unknown_edges_are_refused` assert a non-empty reason for cycle/duplicate/unknown-source/unknown-target/self-loop and that `edges.size()` is unchanged (refused edge not stored). Would fail if any guard in `add_edge` (sim/design.gd:23-36) were removed.
- AC2: ✅ `test_topo_order_respects_edges` asserts size, pairwise `client<lb<app<db` (exact-array assert at test_design.gd:48 also covers the lb→db edge), and `assert_eq(order, d.topo_order())` comparing two independent calls (each call rebuilds a fresh array, so this is a real determinism check). Tie-break-by-insertion-order pinned by the exact array. Fails on any ordering or determinism regression.

## Verification run
- `factory test tests/sim/test_design.gd` → PASS (fresh, 4s)
- `factory gate --item 5 --task 1` → PASS (lint, test)
- Working tree matches commit ab85e13 for both files; no randf/randi/Node/get_tree/print in sim/design.gd (purity + no debug leftovers).
- API matches packet exactly (add_node/remove_node/add_edge/remove_edge/downstream/upstream/topo_order + private _neighbors); Kahn's with insertion-order tie-break; position defaults to [0.0, 0.0] per the two-floats constraint.

## Findings
- [nit] `sim/design.gd:1`: 134 lines across 2 files (86+48) vs packet's ~80. All lines are within the requested API (docstrings, explicit guards); no functional scope creep, but the size budget was exceeded.
- [nit] `sim/design.gd:33`: cycle check runs full `topo_order()` on every `add_edge` — O(V·E) per add. Fine at MVP graph sizes; incremental indegree check would avoid it.
- [nit] `sim/design.gd:10`: `add_node` silently overwrites an existing id (its edges survive, props replaced). Packet doesn't require refusing it; noting in case a later task relies on node identity.

VERDICT: PASS
TASK: T1
BLOCKING: 0
TOP: no blocking issues; line budget exceeded (~134 vs ~80 lines)
