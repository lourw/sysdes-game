## Goal
A `crash` event on a cache resets its warmth to 0 and takes it out of service for the window; when the window ends the cache revives cold. Integration test shows the thundering herd: DB load jumps when the cache dies and stays high while it re-warms (AC3, docs/03 §7 + Cache row).

## Read first (only these; use the line ranges)
- `docs/03-simulation-model.md:225` (Cache row) and `256` (crash row: "A Cache loses its warmth").
- `sim/components/cache_sim.gd:47-63`: `warm()` (no-op while `crashed`) and `crash()` (sets `crashed = true`, `warmth = 0.0`, zeroes servers only for read-through). `pattern` is set at line 27.
- `sim/events.gd` (from T1): window parsing; `sim/simulator.gd`: the events pre-pass at the top of `step()` ("events.apply(t)") that sets `model.capacity_scale` each tick.
- `tests/sim/test_cache.gd:44-53`: the existing unit test for `CacheSim.crash()` — do not duplicate it; this task tests the event path.
- `sim/key_buckets.gd:11-20`: weights — with level `"skew": 0.0` all 16 buckets are 1/16, so a size-S cache (2 buckets, cache_sim.gd:22) has mass 0.125.
- `sim/components/app_sim.gd:35-56`: cache-aside bypass — `out[cache_id] = 0.0 if cache.crashed else _share`; DB units = `3*(1-read_share) + read_share*miss_fraction()`.

## Do
1. `sim/events.gd`: add two pure queries beside `scale()`, iterating the stored crash windows:
   - `func crash_started(id: String, tick: int) -> bool` — true if some crash entry for `id` has `at == tick`.
   - `func crash_ended(id: String, tick: int) -> bool` — true if some entry for `id` has `at + duration == tick` (the window end is exclusive, so the effect is already gone this tick).
2. `sim/components/cache_sim.gd`: remember what revive must restore. Add `var _crash_servers: int = 0`. In `crash()`, change the read-through branch to save first: `if pattern == "read-through" and model.servers > 0: _crash_servers = model.servers; model.servers = 0` (guard keeps repeated crashes safe). Add:
   ```
   ## Crash window over (docs/03 §7): back in service, but cold —
   ## warmth stays 0, so callers see the thundering herd while it re-warms.
   func revive() -> void:
       crashed = false
       if pattern == "read-through" and model.servers == 0:
           model.servers = _crash_servers
   ```
3. `sim/simulator.gd`: in the events pre-pass, extend the loop body: when the node's sim `is CacheSim`, call `crash()` if `_events.crash_started(id, snap.tick)`, else `revive()` if `_events.crash_ended(id, snap.tick)` (cast with `as CacheSim`). The pre-pass already runs before the forward loop, so the App bypasses the cache on the very first crashed tick.

Use tabs, static types everywhere.

## Verify
- New `tests/sim/test_cache_events.gd`, hand-computed with skew 0.0:
  `LEVEL = {"curve": [[0, 100.0], [300, 100.0]], "read_share": 0.9, "skew": 0.0, "events": [{"kind": "crash", "node": "cache", "at": 20, "duration": 5}]}`.
  Design: client→app(S)→cache(S, default cache-aside), app→db(M). DB units per req = `3*0.1 + 0.9*miss`; warm cache miss = `1 - 0.125 = 0.875`.
  - Tick 19 (warm, fill_rate 0.001 * 90/s ⇒ warmth 1.0 by ~tick 12): `assert_almost_eq(sim._sims["cache"].warmth, 1.0, 0.0001)`, `s.edges["app>cache"] == 90.0`, `s.edges["app>db"] ≈ 108.75` = `100*(0.3 + 0.9*0.875)`.
  - Tick 20 (crash): `sim._sims["cache"].crashed == true`, `warmth == 0.0`, `s.edges["app>cache"] == 0.0` (App bypasses), `s.edges["app>db"] ≈ 120.0` = `100*(0.3 + 0.9*1.0)` — the herd: DB load jumps 108.75 → 120.
  - Ticks 21-24: `warmth == 0.0` (warm() is a no-op while crashed).
  - Tick 25 (crash_ended): `sim._sims["cache"].crashed == false`, `s.edges["app>cache"] == 90.0` again, and `s.edges["app>db"]` still ≈ 120.0 (cold cache, miss 1.0 — herd continues while it re-warms).
- `factory test tests/sim/test_cache_events.gd` must pass, then the full gate (`make test`, `make lint`) — existing crash tests (`test_cache.gd:44-53, 177-202`, `test_replica.gd`) must stay green.
- Commit the new `tests/sim/test_cache_events.gd.uid`.

## Constraints
- Expected size: ~30 changed lines across 3 files + ~40 test lines. Much bigger → stop and report.
- Don't touch: `app_sim.gd` bypass logic, `replica_sim.gd`, `node_model.gd`, the read-through blocking semantics in `crash()`.
- `sim/` stays pure RefCounted; no `randf()`/`randi()`; static types everywhere.

## Out of scope
- Replica crash via events (`ReplicaSim.crash()` exists; wiring events to it is later work).
- Autoscale/rewire player actions restoring a cache — only the event window revives here.
- Read-through crash integration test (unit-covered in `test_cache.gd:177-202`).
