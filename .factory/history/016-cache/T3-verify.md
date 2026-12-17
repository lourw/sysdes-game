Verdict: PASS

## AC check
- AC3 (forwarding): ✅ `test_read_through_forwards_misses` — cold tick: `cache>db == 240`
  (miss 1.0), `warmth == 1.0` (0.005*240 capped), `db.rho == 240/1200`; warm tick:
  `cache>db == 210` (hit 0.125 absorbed, DB < App flow). Hand-computed, non-tautological:
  breaking `outbound_shares` or ignoring warmth fails the 210/240 asserts.
- AC3 (unroutable-without-downstream): ✅ `test_read_through_without_downstream_is_unroutable`
  — `nodes["cache"]["unroutable"] == ["read"]`, `error_rate == 1.0` (240/240 fail; matches
  simulator.gd:117-118 non-sink path). The "crashed cache fails reads" half of AC3 is
  explicitly T4 per packet Out-of-scope; task list shows T4 queued for it. `crash()`/warmth
  reset behavior untouched (cache_sim.gd:55-57, T1 tests still pass).
- Cache-aside untouched: `outbound_shares` returns `{}` and `is_sink()` true for
  non-read-through — identical to pre-commit inherited base behavior; T2 tests
  (`test_cache_aside_split_and_warming`, `test_cache_aside_falls_back_when_down`) pass unchanged.
- Docs: docs/03 §3 line 112 "Cache forwards misses to *its own* downstream" matches impl.
- Constraints: diff is only cache_sim.gd (+26) and test_cache.gd (+62); no simulator/app/
  router/game changes. RefCounted-only, no rand. `factory test tests/sim/test_cache.gd` PASS;
  `factory gate --item 16 --task 3` PASS (lint, test).

## Findings
- [nit] `sim/components/cache_sim.gd:83`: `for d in downs:` uses an untyped loop variable
  against CLAUDE.md's "static types everywhere"; `for d: String in downs:` would match
  router.gd:90 style. Cosmetic only (simulator.gd does the same); no behavior impact.
