Verdict: PASS

## AC check
- AC2: ✅ `test_crash_event_routes_reads_to_the_other_replica` (tests/sim/test_replica.gd:76). The crash arrives as a level event on r1; at tick 39 it asserts app>r1 = 0, app>r2 = 360 (0.9 × 400 to the one healthy replica), app>db = 120 (3 × 0.1 × 400 writes), error_rate = 0. Would fail if the generic edge path (simulator.gd:379-388, `comp.crash()`/`comp.revive()` for every node, FailoverOperation gated on primary+standby) regressed to per-type branches, or if `_replica_split` (app_sim.gd:77,96-97) stopped zeroing a crashed replica's share. All component types inherit the base flag (only CacheSim overrides, calling super), so one path serves every type.
- AC3: ✅ `test_healthy_follows_the_crash_window` (tests/sim/test_events.gd:73). Asserts db `healthy` false on ticks 5-14 and true on ticks 4 and 15 — both window boundaries — plus the untouched app stays healthy. Reverting `res["healthy"] = not sim.crashed` (simulator.gd:422) to `true` fails the tick-5 assertion; a broken revive fails tick 15. Edge loop runs before the snapshot loop, so flags land in the same tick's snapshot; `promote_standby` (simulator.gd:259) reviving on failover is the documented early end of the window, not a leak.

## Evidence
- `factory test tests/sim/test_replica.gd` PASS; `factory test tests/sim/test_events.gd` PASS; `factory gate --item 100 --task 2` PASS (lint, test). Both required test functions exist at HEAD with the packet's exact numbers.
- Scope: diff touches only sim/ comments + one line, and tests/; `game/` untouched. Hand-computed numbers (360/120, mu 500 S replica, mu 1500 App L) verified against app_sim.gd:22 and the db tables; deterministic (seeded, no randf).

## Findings
- none blocking; no nits worth filing. Comments corrected per packet match the code paths checked.
