## Goal
Implement level-scheduled `crash` and `degrade` (docs/03 §7): a new pure `sim/events.gd` that answers "what is node X's capacity scale at tick T", wired into `Simulator.step()`. Crash = capacity 0 (inbound traffic drops, i.e. errors). Degrade = capacity × factor.

## Read first (only these; use the line ranges)
- `docs/03-simulation-model.md:250-263`: the event table (`crash`, `degrade`) and the tick-order list at 165-177 (`events.apply(t)` runs before the forward pass).
- `sim/node_model.gd:21-37`: capacity math. The `if capacity <= 0.0` early return already turns every inbound request into a drop — that IS crash behavior.
- `sim/simulator.gd:25-37` (`_init`) and `76-97` (`step()` start: `snap.tick = _tick; _tick += 1`, then sources, then the forward loop).
- `tests/sim/test_simulator.gd:1-52`: test style — flat `LEVEL` dict, `_one_app()` Design builder, `assert_almost_eq(..., 0.0001)`.

## Do
1. `sim/node_model.gd`: add `var capacity_scale: float = 1.0  # events: 0 crash, 0.3 degrade (docs/03 §7)`. In `step()` line 22 change to `var capacity: float = float(servers) * mu * capacity_scale`. `rho` (line 36) then reflects the scaled capacity automatically; `mu` and `service` stay untouched (degrade cuts capacity, not service time).
2. New `sim/events.gd`, `class_name Events extends RefCounted`. Effects are pure functions of `(id, tick)` derived from the level data — nothing to restore at window end, so replays stay deterministic:
   - `_init(level: Dictionary)` reads `level.get("events", [])`. Entry shape: `{"kind": "crash"|"degrade", "node": id, "at": tick, "duration": ticks}` plus `"factor": float` for degrade. Skip (ignore) entries that are not Dictionaries, have empty `node`, `at < 0`, `duration <= 0`, unknown `kind`, or a degrade `factor` outside `[0.0, 1.0)`. Store crashes as `[id, at, at + duration]` and degrades as `[id, at, at + duration, factor]`.
   - `func scale(id: String, tick: int) -> float`: 0.0 if a crash window covers the tick (`at <= tick < at + duration`), else the factor of the first covering degrade window, else 1.0.
3. `sim/simulator.gd`: add member `var _events: Events`; in `_init` after line 29 add `_events = Events.new(level)`. In `step()`, right after `_tick += 1` (line 88), add the events.apply step (docs §2 order step 4) — it must run before any node steps so the LB (T2) can read fresh scales of downstreams that come later in topo order:
   ```
   # events.apply(t), docs/03 §2 step 4: scale capacities for this tick.
   for eid in _design.nodes:
       _sims[eid].model.capacity_scale = _events.scale(eid, snap.tick)
   ```
4. `docs/03-simulation-model.md`: after the §7 event table (line 262) add a short paragraph stating the level-JSON entry shape above (`at` = first affected tick, `duration` = number of ticks, 1 tick = 1 s). The docs are the source of truth; this pins the format.

Use tabs, static types everywhere.

## Verify
- New `tests/sim/test_events.gd` (copy the style of `test_simulator.gd:1-52`):
  - `test_scale_windows`: `Events.new({"events": [{"kind": "crash", "node": "db", "at": 5, "duration": 10}, {"kind": "degrade", "node": "web", "at": 0, "duration": 3, "factor": 0.3}]})`. Assert `scale("db", 4) == 1.0`, `scale("db", 5) == 0.0`, `scale("db", 14) == 0.0`, `scale("db", 15) == 1.0`; `scale("web", 0) == 0.3`, `scale("web", 2) == 0.3`, `scale("web", 3) == 1.0`; `scale("other", 6) == 1.0`.
  - `test_malformed_events_ignored`: unknown kind, missing `node`, `duration: 0`, and a bare String entry — every `scale` returns 1.0.
  - `test_crash_errors_then_recovers`: design client→app(S)→db(M) (`_one_app` pattern), `LEVEL = {"curve": [[0, 100.0], [300, 100.0]], "read_share": 1.0, "events": [{"kind": "crash", "node": "db", "at": 5, "duration": 10}]}`. Amp is 1.0 so the db takes 100 units. Ticks 0-4: `s.nodes["db"]["dropped"] == 0.0`, `s.error_rate == 0.0`. Tick 5: `s.nodes["db"]["throughput"] == 0.0`, `s.error_rate == 1.0` (all 100 req/s drop). Tick 14: still 1.0. Tick 15: `s.error_rate == 0.0`, db throughput 100.0.
  - `test_degrade_cuts_capacity`: same design, `events = [{"kind": "degrade", "node": "app", "at": 0, "duration": 10, "factor": 0.3}]`. App S mu 300 → degraded capacity 90. Tick 0: `rho == 100.0 / 90.0` (assert_almost_eq 0.0001), backlog 10.0; tick 9: `rho == 100.0 / 90.0`; tick 10: `rho == 100.0 / 300.0` (capacity back, backlog drains).
- `factory test tests/sim/test_events.gd` must pass, then the full gate (`make test`, `make lint`).
- Godot import generates `sim/events.gd.uid` and `tests/sim/test_events.gd.uid` — commit both.

## Constraints
- Expected size: ~55 code lines (events.gd ~40, node_model.gd 2, simulator.gd 5, docs 4) plus ~55 test lines. Much bigger → stop and report.
- `sim/` stays pure RefCounted; no `randf()`/`randi()`; static types everywhere.

## Out of scope
- LB health checks / detection delay (T2), cache warmth on crash (T3).
- `zone_outage`, `slow_network`, `bad_deploy` (listed in docs §7 but later milestones).
- The `res["healthy"] = true` line in `simulator.gd:111` — leave it.
- `level_validator.gd` per-entry event validation — the scheduler ignores malformed entries; don't touch the validator.
