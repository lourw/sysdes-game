Verdict: PASS

## AC check
- AC2: ✅ `test_split_evenly_across_healthy` (3 ids -> exactly 1/3 each, assert_almost_eq 0.0001) and `test_route_priority_then_split` (2 replicas -> 0.5 each, db absent). Both fail if the split is skipped, uneven, or ignores priority/health.

## Findings (FAIL only if at least one is blocking)
- None blocking. `split()` matches the packet exactly (partial healthy map via `healthy.get(id, true)`, unhealthy ids absent, empty result for empty/all-unhealthy input); `route()` is exactly `split(targets(cls, downs), healthy)`; the required comment on mixed accepts-all fallback tiers is present (sim/router.gd:58-59).
- Verified: static types throughout; sim/ purity holds (gate lint PASS); only `sim/router.gd` and `tests/sim/test_router.gd` touched; no randomness (exact `1.0/n` fractions); no T3 scope creep.
- `factory test tests/sim/test_router.gd` PASS; `factory gate --item 15 --task 2` PASS (lint + test).
