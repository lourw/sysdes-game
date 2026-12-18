Verdict: PASS

## AC check
- AC3: ✅ `test_cache_crash_thundering_herd` (tests/sim/test_cache_events.gd:30) — tick 20 asserts `crashed==true`, `warmth==0.0`, `app>cache==0.0` (bypass) and `app>db` jumping 108.75→120.0; ticks 21-24 assert no re-warming; tick 25 asserts cold revive (`crashed==false`, reads back at 90, DB still 120). Expected values are hand-recomputed from the level params (3×0.1 + 0.9×miss, mass 0.125 at skew 0) and match `app_sim.gd:52-55` share math, so the test is not tautological: unwiring `crash()`, the warmth reset, or `revive()` each breaks a specific assertion. `factory test tests/sim/test_cache_events.gd`, `test_cache.gd`, `test_replica.gd` all pass; `factory gate --item 22 --task 3` PASS (lint + test).

## Findings
- [nit] `sim/simulator.gd:99-102`: with two overlapping crash windows on one cache (e.g. {at:20,dur:5} + {at:22,dur:5}), the first window's `crash_ended` edge at tick 25 calls `revive()` while the second window is still open — `crashed` goes false and the App stops bypassing even though `scale()` is still 0.0. Scenario is level-data-dependent and the elif logic is exactly what the packet specified, so this is a spec limitation, not a deviation; guard with `scale(eid, tick) > 0.0` before reviving if overlap ever becomes legal.

Scope: diff matches the packet line-for-line (3 sim files + test + .uid); no forbidden files touched; `sim/` stays pure, no randf/randi, static types throughout.
