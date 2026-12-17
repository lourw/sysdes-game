Verdict: PASS

## AC check
- AC1: ✅ test_router.gd covers all 8 packet-specified cases (accepts membership incl. unknown type, replica>db for read, replica never takes writes, empty when nothing accepts, lb>app for api, accepts-all fallback, static→app, input order inside tier). focused `factory test` PASS; `factory gate --item 15 --task 1` PASS (lint+test). PRIORITY/ACCEPTS constants verified line-by-line against docs/03 §3 rules 1-5 (lines 109-116) and the Accepts table (lines 222-227); docs note added right after line 119 as asked.

## Findings
- [nit] `tests/sim/test_router.gd:38`: the "accepts-all only when no chain type present" rule is only tested with app0 alone as downstream. Scenario: if `rank == -1` mapping in `sim/router.gd:46-47` broke (out-of-chain ranked before chain), every current test still passes. Add `assert_eq(Router.targets("read", {"app0": "app", "rep0": "replica"}), ["rep0"])` to discriminate. Implementation itself is correct.
- [nit] Packet asked for `assert_array_eq`; the tests use `assert_eq` on arrays (passes in Godot 4 via element-wise ==, functionally equivalent).

Non-issues checked: sim/ purity (RefCounted, static-only, no randomness) — lint passes; no forbidden files touched (diff is docs/03, sim/router.gd, tests/sim/test_router.gd, 2 .gd.uid files); no debug code; `targets("job", {"app0":"app"})` returning ["app0"] follows the packet algorithm literally (empty chain ⇒ all accepting ids tie at rank 0) and is consistent with the DECIDED accepts-all fallback assumption; unknown cls returns [] because ACCEPTS has no such class.
