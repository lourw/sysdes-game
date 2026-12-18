## Goal
Provisioning a new read-replica server gets a `syncing` phase: it copies from the primary for 120 s, adding read load to the primary equal to 20% of the primary's capacity while it runs, and the new capacity only accepts reads when sync completes (AC2). T1 has merged: `Simulator.component(id)` exists and `ProvisionOperation` reads per-type times.

## Read first (only these; use the line ranges)
- `sim/operations/provision_operation.gd` (whole file): the pattern to copy for start/advance/boot_remaining/on_cancelled.
- `sim/operations/operation.gd` (whole file): the base you extend.
- `sim/simulator.gd:60-88` (`_make_operation`), `sim/simulator.gd:157-178` (`_advance_operations`), `sim/simulator.gd:221-231` (source loop building `incoming`, then the forward loop): where you wire the op and merge its extra load.
- `sim/components/replica_sim.gd` (whole) and `sim/components/db_sim.gd:48-51` (`is_primary`; ReplicaSim answers false).
- `tests/sim/test_replica.gd:1-35`: graph + LEVEL to copy; `tests/sim/test_operations.gd:20-52`: op-assertion style.
- `docs/03-simulation-model.md:290-304` (§7b table), `docs/02-core-loop.md:118`.

## Do
- `sim/operations/operation.gd`: add virtual
  `func extra_load(_sim: Simulator) -> Dictionary: return {}` — "node id -> req/s injected into that node's incoming while this op runs (docs/03 §7b)".
- New `sim/operations/replica_sync_operation.gd`: `class_name ReplicaSyncOperation extends Operation`, doc comment citing docs/03:297 + docs/02:118.
  - `const SYNC_TICKS := 120` (docs/02:118), `const SYNC_SHARE := 0.2` (the "+X%" of docs/03:297 fixed at 20%).
  - `var _primary: String` plus the `_started_at`/`_done_at`/`_charged` trio from ProvisionOperation.
  - `_init(node_id: String, primary_id: String)`: `kind = "provision"`, `node = node_id`, `phase = "syncing"`, `_primary = primary_id`.
  - `start`/`on_cancelled`: mirror ProvisionOperation (charge at order time via `sim.charge_running(node)`, refund via `sim.remove_running(node, _charged)`).
  - `advance`: progress over SYNC_TICKS; while `sim.tick < _done_at` return (phase stays `"syncing"` — no health-check phase); else `phase = "in_rotation"`, `sim.add_server(node)`, `done = true`.
  - `boot_remaining(sim)`: `_done_at - sim.tick`.
  - `extra_load(sim)`: return `{}` when `_primary` is empty or `sim.component(_primary)` is null; else `{_primary: SYNC_SHARE * float(p.model.servers) * p.model.mu * p.model.capacity_scale}` (static-typed).
- `sim/simulator.gd`:
  - Add `func _find_primary() -> String`: loop `_sims`, return the id whose value is a `DbSim` with `is_primary()` true (method call, no type string), `""` if none.
  - In `_make_operation`'s `add_app` branch: if `_sims[id] is ReplicaSim` return `ReplicaSyncOperation.new(id, _find_primary())`, else keep returning `ProvisionOperation.new(id)`.
  - In `step()`, right after the source loop that fills `incoming` (before the forward loop over `_order`): for each not-done op in `operations`, add each `extra_load(self)` entry into `incoming` (`incoming[n] = float(incoming.get(n, 0.0)) + load`). Do NOT add it to `emitted` — replication load is internal, not client traffic.
- Docs: in `docs/03-simulation-model.md:297` replace `+X% of primary capacity` with `+20% of the primary's capacity (servers x mu)` and state the 120 s sync.

DECIDED: sync takes exactly 120 s (docs/02 says "120s+") and X = 20% (docs/03 leaves it open); flat load while syncing, not scaled by progress.

## Verify
- New file `tests/sim/test_replica_sync.gd`, two tests, graph + LEVEL copied from `tests/sim/test_replica.gd:7-22` (client, app S, db M, replica M; edges client>app, app>db, app>replica; LEVEL curve 200 flat, read_share 0.9), seed 12345. Queue `{"kind": "add_app", "node": "replica"}` before the first step.
  1. `test_replica_server_syncs_for_120_ticks`: tick-0 snapshot: `s.nodes["replica"]["booting"] == [120]`; `sim.operations.size() == 1`, op `kind == "provision"`, `phase == "syncing"`. Steps 1..119: op alive, `sim._sims["replica"].model.servers == 1`, replica rho stays `almost 180.0 / 1200.0` (reads 0.9 x 200; no extra read capacity while syncing). Step tick 120: `sim.operations.size() == 0`, servers == 2. Tick 121: replica rho `almost 180.0 / 2400.0` (it accepts reads only now).
  2. `test_sync_loads_primary`: same run, watch `s.nodes["db"]["rho"]`. Baseline before queueing: `almost 60.0 / 1200.0` (writes 3 x 0.1 x 200; see `test_replica.gd:41-43`). While syncing (check one tick mid-run, e.g. tick 5 and tick 115): `almost (60.0 + 0.2 * 1200.0) / 1200.0` = `300.0 / 1200.0`. Tick 121: back to `almost 60.0 / 1200.0`. Use `assert_almost_eq(..., 0.0001)` like the existing tests.
- `factory test tests/sim/test_replica_sync.gd`, then full `factory gate`.

## Constraints
- Expected size: ~55 changed/new lines in sim/ + a ~60-line test file. Much bigger -> stop and report.
- `sim/` pure; static types; no RNG (replay determinism).
- Commit the new script's generated `.uid` with it.
- Don't touch: `provision_operation.gd`, `cache_sim.gd`, deploy ops, `game/`.

## Out of scope
- Choosing the primary from several DBs (first `is_primary()` wins; multi-primary is out of MVP).
- Replica failover/promotion, DB resize, adding replica nodes mid-run (052), UI buttons.
- Extra load on the snapshot's edge rates or `emitted` traffic total.
