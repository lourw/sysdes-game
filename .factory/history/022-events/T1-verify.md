Verdict: PASS

## AC check
- AC1: ✅ `test_scale_windows` pins crash scale to 0.0 on [5,15) with exact boundary asserts (4→1.0, 5→0.0, 14→0.0, 15→1.0). `test_crash_errors_then_recovers` drives the real Simulator: ticks 5-14 `error_rate == 1.0` and db `throughput == 0.0` (LB/upstream keeps sending into the crashed db and every request errors — no health-check suppression, which is correct pre-T2), tick 15 recovers at 100.0. Would fail if `* capacity_scale` were dropped, the simulator apply-loop removed, or the window off-by-one.
- AC2: ✅ `test_scale_windows` pins degrade factor 0.3 on [0,3). `test_degrade_cuts_capacity` hand-computes rho = 100/90 for ticks 0-9 (capacity 300×0.3), backlog +10/tick, and rho = 100/300 at tick 10. `mu`/service untouched (diff only touches the `capacity` line). Fails if the scale stops applying.

## Evidence
- `factory test tests/sim/test_events.gd` → PASS (4 tests). `factory gate --item 22 --task 1` → PASS (lint, test).
- Malformed-entry skipping implemented and tested (unknown kind, missing node, duration 0, factor 1.5, bare String).
- Apply order matches packet: scale set right after `_tick += 1` using `snap.tick`, before the forward pass; mid-run-added nodes get sims in the defensive loop above it, so no missing-key on `_sims[eid]`.
- Constraints held: RefCounted-only, no rand, docs §7 entry shape pinned, both `.uid` files committed, `healthy` line and validator untouched. Diff is +153/-1 across exactly the 7 packet files — no scope creep.

## Findings
- [nit] `sim/node_model.gd:24`: pre-existing `capacity <= 0.0` early-return reports `"backlog": 0.0` but leaves the internal `backlog` frozen. Scenario: node overloaded pre-crash (backlog 500) → snapshot hides the backlog during the crash, then it resurfaces as a throughput spike on the first recovered tick. Packet chose this branch deliberately; noting for T2/T3 awareness only.

No blocking findings.
