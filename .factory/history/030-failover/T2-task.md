## Goal
When a level `crash` event hits a DB Primary that has `standby: true` (T1), the sim automatically starts a ~30s failover: writes error during the gap, then the standby is promoted and the node serves writes again (docs/03-simulation-model.md:302, docs/02-core-loop.md:145).

## Read first (only these; use the line ranges)
- `sim/simulator.gd:152-163`: the per-tick event loop; the CacheSim `crash_started`/`crash_ended` edge pattern you extend.
- `sim/events.gd:13-16,40-66`: crash windows stored as `[id, start, end_exclusive]`; `scale()` returns 0.0 inside a window; `crash_started`/`crash_ended` are exact-edge queries.
- `sim/operations/provision_operation.gd:1-48`: the Operation pattern to copy (const tick counts, `_started_at`/`_done_at`, `advance` phase transitions).
- `sim/components/replica_sim.gd:11-16`: `crash()` sets `servers = 0` → `NodeModel.step` capacity-0 branch drops everything (`sim/node_model.gd:24-34`).
- `sim/simulator.gd:115-136`: `_advance_operations` (ops advance once per tick at the start of `step`, before the event loop; done ones drop out).
- `tests/sim/test_remove_operation.gd:1-33`: flat level dict + graph style to copy.

## Do
- `sim/components/db_sim.gd`: add `var crashed: bool = false`, `crash()` (set flag, `model.servers = 0`) and a **safe** `revive()` (if `crashed`: clear flag, `model.servers = 1`). Safe = calling `revive()` on a healthy db must not add a server.
- `sim/events.gd`: add `consume_crash(id: String, tick: int) -> void` that ends every crash window for `id` at `tick` (for each stored `[id, start, end]`: `end = tick` when `tick < end`), so `scale()` stops returning 0.0 from `tick` on. Idempotent.
- New `sim/operations/failover_operation.gd` (commit its `.uid`): `class_name FailoverOperation extends Operation`; `const PROMOTE_TICKS := 30` (docs/03:302 "~30s"); `_init(node_id)` sets `kind = "failover"`, `phase = "promoting"`; `start(sim)` records `_started_at`/`_done_at = sim.tick + PROMOTE_TICKS`; `advance(sim)` sets `progress` (like provision:30), and at `sim.tick >= _done_at`: `phase = "promoted"`, `sim.promote_standby(node)`, `done = true`. No `boot_remaining`, no cost charges (the standby was billed from run start via T1).
- `sim/simulator.gd`, in the event loop at 152-163: for a node whose design dict (`_design.nodes[eid]`) has `type == "db"` and sim `d: DbSim = _sims[eid] as DbSim`: on `_events.crash_started(eid, snap.tick)` call `d.crash()` and, if `bool(_design.nodes[eid].get("standby", false))`, `operations.append(FailoverOperation.new(eid))`. On `_events.crash_ended(eid, snap.tick)` call `d.revive()` (covers windows shorter than 30s; safe revive + window consume mean the two edges cannot double-restore). Do not change the CacheSim branch's behavior; the `type == "db"` guard keeps replicas (ReplicaSim) out.
- `sim/simulator.gd`: add `promote_standby(id: String) -> void` — `(_sims[id] as DbSim).revive()` then `_events.consume_crash(id, tick)`. Public, mirroring how `charge_running`/`add_server` keep invariants in the Simulator.
- Docs: append one bullet under `### Failover` in `docs/02-core-loop.md` (~after line 145): automatic failover promotes the standby ~30 s after the crash and ends the crash window at promotion.

## Verify
- Add `tests/sim/test_failover.gd`: graph client→app(S)→db(S `{"standby": true}`); level `{"curve": [[0, 100.0], [400, 100.0]], "read_share": 0.5, "starting_cash": 1000.0, "revenue_per_request": 0.0, "ticks_per_month": 600.0, "events": [{"kind": "crash", "node": "db", "at": 100, "duration": 1200}]}`, seed 12345. (db S μ=500, ×3 write cost ⇒ the app sends 100·(0.5+1.5)=200 capacity units, ρ=0.4: zero errors before/after.)
  - Loop `sim.step()` capturing snapshots at ticks 99/100/130. Hand-computed: s99 `nodes["db"]["error_rate"]` 0.0; s100 `nodes["db"]["error_rate"]` 1.0 (capacity 0 → all dropped; use node-level rates, NOT `snap.error_rate`, whose denominator is un-amplified emitted req/s) and `nodes["client"]["error_rate"]` 1.0 (propagates: app's error comes wholly from the db); one live op with `kind == "failover"`, `phase == "promoting"`; db `error_rate` stays 1.0 through tick 129; s130 db `error_rate` 0.0 and `sim.operations.is_empty()` (promotion completed at the start of tick 130 — exactly 30 erroring ticks, 100..129).
  - `sim.action_log.is_empty()`: failover is automatic, never a player action.
  - Short-window edge case: same graph, `duration: 10` → db revives at tick 110 via the `crash_ended` edge (db `error_rate` 0.0 at s110) and the op finishes at 130 with servers still 1 (no double restore): assert s130 `nodes["db"]["rho"]` ≈ 0.4 (delta 0.01) and db `error_rate` 0.0.
- `factory test tests/sim/test_failover.gd`, then the full gate.

## Constraints
- Expected size: ~20 lines `db_sim.gd`, ~12 `events.gd`, ~35 new operation file, ~12 `simulator.gd`, 1 doc line, ~80-line test. If much bigger, stop and report.
- Crash comes only from level events — never add randomness, never call `randf()`/`randi()`.
- Static types everywhere; `sim/` stays pure.

## Out of scope
- The no-standby restore path (T3) — with no standby the crash window simply runs its course.
- Manual replica promotion, DB resize / planned failover (out of MVP).
- Reads routing to replicas during the gap (falls out of existing routing: crashed db drops, replicas unaffected — add nothing).
- Any UI/snapshot surface for the promoting phase.
