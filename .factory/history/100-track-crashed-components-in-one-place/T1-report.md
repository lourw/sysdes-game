Status: done
Gate: PASS (lint, test)
## Changed
- `sim/components/component_sim.gd`: added the shared `crashed: bool = false` flag plus `crash()` (sets it) and `revive()` (safe clear, no-op when healthy) — the base contract now owns the crash state.
- `sim/components/cache_sim.gd`: removed the local `crashed` and `_crash_servers`; `crash()` is now `super.crash()` + `warmth = 0.0`; removed the `revive()` override (base safe-revive suffices) — no `servers` edits left.
- `sim/components/db_sim.gd`: removed the local `crashed`, `crash()` and `revive()` (all were servers edits); inherits the base flag/methods; comments updated.
- `sim/components/replica_sim.gd`: comment-only — flag/crash now come from `ComponentSim`, and replica crash events act through the flag's zero capacity.
- `sim/simulator.gd` (`step`): events block restructured — crash edges (all component types, DB-standby failover start kept) run first, then `capacity_scale = 0.0 if crashed else _events.scale(...)`. A crash is now zero capacity from the flag; nothing edits `servers` for a crash.
- `tests/sim/test_components.gd`: `test_replica_crash_zeroes_capacity` pinned the old contract (crash zeroes the pool standalone); updated to the new one — asserts the flag, `servers` unchanged (== 1), and that the simulator's flag→capacity-0 conversion produces the same drop/throughput numbers.

## Tests
- `test_rolling_deploy_during_a_crash_keeps_the_pool` in `tests/sim/test_cache_events.gd`: client→app→read-through cache→db chain, 50 req/s, cache crash at tick 2 for 10 ticks, rolling deploy queued after 5 steps; proves `servers` (model and snapshot) never goes negative over 100 more steps and the pool ends at exactly 1 server. Failed before the fix (negative pool at tick 66, 0 servers at the end); passes after.
- Full gate: failover, db-restore, standby, replica, cache and rolling-deploy suites stay green with the same numbers.

## Follow-ups
- The direct-`crash()` unit tests in `tests/sim/test_cache.gd` pass unchanged because the flag check in `step()` applies zero capacity on every tick (not only on event edges); worth keeping that property in mind if scaling ever moves elsewhere.
- Docs needed no change: docs/03 §7 already specifies crash as "Capacity 0", which the flag now implements more faithfully than the servers edit.
