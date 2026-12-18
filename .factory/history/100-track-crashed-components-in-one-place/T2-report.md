Status: done
Gate: PASS (lint, test)
## Changed
- `sim/simulator.gd`: forward pass now sets `res["healthy"] = not sim.crashed` instead of hardcoded `true` — a snapshot reports `healthy: false` exactly while the component's crash flag is set (AC3).
- `sim/components/replica_sim.gd`: corrected the crash comments — replicas DO take the generic crash edges (crash()/revive() in simulator.gd); App's `_replica_split` routes reads around a crashed replica (inbound 0, no drops) and the capacity-0 branch is only the backstop; `is_primary()` comment now says replicas never *start* a failover rather than "take no crash edges".
- `sim/components/db_sim.gd`: "same tables, plus crash" → "crash inherited"; `is_primary()` comment clarified that a primary with a standby also starts the failover operation.
- The packet's first Do item (generic `crash_started→crash()` / `crash_ended→revive()` for every node, FailoverOperation only for a standby-backed primary) was already in place at HEAD from T1's simulator.gd rewrite; verified, no change needed.
## Tests
- `test_crash_event_routes_reads_to_the_other_replica` in `tests/sim/test_replica.gd`: a level crash event on r1 (tick 5, 100 ticks) at 400 req/s / read_share 0.9 gives, at tick 39, `app>r1` 0, `app>r2` 360, `app>db` 120 and error rate 0 — the App sends no reads to an event-crashed replica (AC2). Passes on HEAD (T1 + existing app_sim skip); now pinned by a test.
- `test_healthy_follows_the_crash_window` in `tests/sim/test_events.gd`: DB crash at tick 5 for 10 ticks is `healthy: false` on ticks 5–14 and `true` on ticks 4 and 15; the untouched app stays healthy throughout (AC3). Failed before the one-line simulator change, passes after.
## Follow-ups
- None. Nothing outside the packet touched; `game/` untouched (its `Health.state` consumer already defaults to the flag).
