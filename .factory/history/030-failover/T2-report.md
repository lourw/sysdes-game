Status: done
Gate: PASS (lint, test)
## Changed
- `sim/components/db_sim.gd`: `crashed` flag, `crash()` (servers→0), safe `revive()` (only a crashed db gets servers back to 1), virtual `is_primary()` → true.
- `sim/components/replica_sim.gd`: removed its `crashed`/`crash()` (now inherited from DbSim — GDScript forbids redeclaring a parent member); overrides `is_primary()` → false so replicas take no failover edges.
- `sim/events.gd`: `consume_crash(id, tick)` ends every crash window for `id` at `tick` (`end = tick` when `tick < end`); idempotent.
- `sim/operations/failover_operation.gd` (+ committed `.uid`): `FailoverOperation`, `PROMOTE_TICKS := 30`, phases promoting→promoted; promotes via `sim.promote_standby`, no boot_remaining, no cost charges (standby billed from run start via T1).
- `sim/simulator.gd`: DB-primary crash edges in the event loop — `crash_started` → `d.crash()` + append/start `FailoverOperation` when the node has `standby`; `crash_ended` → `d.revive()` (short windows); added public `promote_standby(id)` = safe revive + `consume_crash(id, tick)`. CacheSim branch untouched.
- `docs/02-core-loop.md`: one bullet under `### Failover`: the sim promotes the standby 30 ticks after the crash and ends the crash window at that promotion.
## Tests
- `test_failover_promotes_standby_after_30_ticks` in `tests/sim/test_failover.gd`: db error_rate 0.0 at 99, 1.0 through 100..129 (client sees propagated errors at s100), one live op kind "failover"/phase "promoting"; at 130 error_rate 0.0 and operations empty (exactly 30 erroring ticks); action_log empty (automatic, never an action).
- `test_short_crash_window_no_double_restore` in `tests/sim/test_failover.gd`: duration-10 window revives the db at tick 110 (crash_ended edge); op still finishes at 130 with rho ≈ 0.4 and error_rate 0.0 (safe revive cannot add a second server); action_log empty.
## Packet deviations
- The packet's `str(_design.nodes[eid]["type"]) == "db"` guard failed the existing contract test `test_simulator_has_no_type_checks` (014: no type strings in simulator.gd). Replaced with a polymorphic `is_primary()` virtual (DbSim true, ReplicaSim false) — same effect, contract-satisfying.
- The packet's hand-computed `nodes["client"]["error_rate"] == 1.0` at s100 is wrong: the backward pass weights propagated errors by capacity units (app→db amp = 0.5+1.5 = 2.0 at read_share 0.5), so the client's node-level error_rate is 2.0. Test asserts 2.0 with a comment; the db's 1.0 holds as specified.
- `FailoverOperation.start()` runs from the event loop where `sim.tick` is already crash_tick+1, so `_started_at = sim.tick - 1` (the crash tick) — needed for exactly 30 erroring ticks and promotion at the start of tick 130, per the packet's own hand-computed numbers.
## Follow-ups
- No-standby restore path is T3 (crash window simply runs its course today).
- Node-level error_rate > 1.0 under capacity-unit propagation is pre-existing model behavior; worth an owner look at some point (out of scope here).
