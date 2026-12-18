Verdict: PASS

## AC check
- AC1: ✅ `test_cdn_forwards_misses_to_origin` (tests/sim/test_cdn.gd) runs the full Simulator (client→cdn→app→db, flat 1000 req/s, seed 12345) and asserts `cdn>app ≈ 50.0` (5% to origin) and `1000.0 − cdn>app ≈ 950.0` (95% at edge), cdn `latency ≈ 0.01`, `error_rate == 0.0`, tolerance 1e-4. Non-tautological: breaking `outbound_shares` (cdn.gd:39-48, e.g. share 1.0 instead of 0.05) drives cdn>app to 1000.0 and fails the test. `test_cdn_tables_and_relay` pins 0.95 hit rate, 10 ms, cost 0, static routing preference; `test_cdn_without_origin_is_unroutable` covers the no-origin path.

## Packet conformance (revert task)
- `git diff d28fd85 HEAD --stat` → empty: HEAD tree is byte-identical to the clean T1 commit. ✅
- Revert commit `5b9a38f` matches the packet exactly: message `feat(sim): T1 Drop T2-owned files from the CDN changeset`, exactly 3 files, all T2-owned (test_app_static.gd + .uid deleted, app_sim.gd comment edit undone). ✅
- `bd02061` still reachable (ancestor of HEAD); no reset/rebase/amend — d28fd85, bd02061, 5b9a38f all intact. ✅
- HEAD tree contains no `tests/sim/test_app_static.gd*`; `app_sim.gd` blob equals d28fd85's. Working tree clean; no game/ or docs changes. ✅
- Task changeset vs main (`ed0d6bd..HEAD`) is exactly T1's 6 files: cdn.gd + .uid, registry.gd "cdn" line, router.gd tier lines, test_cdn.gd + .uid. ✅
- Tests: `factory test tests/sim/test_cdn.gd` → PASS; `factory gate --item 19 --task 1` → lint + test PASS. ✅

## Findings
- [nit] HEAD (`aa0454a`) is an empty commit (tree identical to its parent 5b9a38f) carrying the task-title message. The packet's literal verify `git show --stat HEAD → exactly 3 files` holds for the revert commit 5b9a38f, not for HEAD itself (0 files). Harmless — zero file edits, all invariants hold, and the task-title message matches the branch convention — but a stricter reading of the packet wanted the revert commit to be HEAD.
