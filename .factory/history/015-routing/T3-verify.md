Verdict: PASS

## AC check
- AC3: ✅ `test_unroutable_classes_recorded_on_nodes` + `test_lb_without_downstream_is_all_unroutable` (tests/sim/test_simulator.gd:231,248) and `test_unroutable_lists_classes_with_no_target` (tests/sim/test_router.gd:88). Hand-verified against ACCEPTS/PRIORITY: app→rep0 yields ["api","write","job"] (only `read` accepted by replica), client→app yields [], lb with no downstream yields all 5 CLASSES in order, rep0 (sink) has no key. Missing-key or wrong-order breaks the asserts (dictionary access throws on absent key), so the tests are not tautological.

## Evidence
- `factory test tests/sim/test_router.gd` PASS (15/15, new test in log); `factory test tests/sim/test_simulator.gd` PASS (13/13, both new tests in log); `factory gate --item 15 --task 3` PASS (lint, test).
- Diff is additive-only (77 insertions, ~70 expected): scalar error counting at sim/simulator.gd:113-115 and :154-156 untouched; error_rate, cash, snap.edges unchanged.
- Sinks correctly get no key: replica/db resolve to DbSim (registry.gd:11), which does not override `forward_classes`, so the base `[]` (component_sim.gd:30) skips the block at simulator.gd:106.
- `res["unroutable"]` set after `snap.nodes[id] = res` is fine (Dictionary is by reference); `Snapshot.to_dict()` ships `nodes` (snapshot.gd:19).
- App omitting `static` matches the packet decision (docs/03:222, absorbed not routed); client `["api"]`, lb `Router.CLASSES`, app 4-class list all match the packet.

## Findings
- [nit] tests/sim/test_router.gd:91 and test_simulator.gd:243: packet's Verify section specified `assert_array_eq`; builder used `assert_eq` with array literals. GUT compares arrays element-wise so semantics are equivalent; cosmetic deviation only.
- [nit] sim/simulator.gd:110: `for d in downs:` leaves the loop var untyped (CLAUDE.md asks for static types), though it matches the pre-existing style at :118 and lint passes.

None blocking.
