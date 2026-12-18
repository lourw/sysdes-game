## Goal
Live provisioning (`add_app` action -> `ProvisionOperation`) currently always takes 60 s boot + 5 s health check. Give each component type its own times (cache 30 s, queue/worker 45 s; app keeps 60+5) and make a newly joining cache server cold: the pool's warmth spreads so the new server adds no cached content (AC1: "A new cache joins after 30 s with warmth 0").

## Read first (only these; use the line ranges)
- `sim/operations/provision_operation.gd` (all 48 lines): the op you modify. Keep the three consts — `rolling.gd` and `blue_green.gd` reference `ProvisionOperation.BOOT_TICKS`/`TOTAL_TICKS`.
- `sim/components/component_sim.gd:48-62`: copy this `warm()`-style virtual-method pattern for the new per-type hooks.
- `sim/components/cache_sim.gd:1-75`: CacheSim; `warmth`, `warm()`, `hit_rate()` = mass x warmth.
- `sim/components/queue.gd:1-20` and `sim/components/worker.gd:1-16`: add the overrides there.
- `sim/simulator.gd:91-98` (`charge_running`) and `sim/simulator.gd:129-131` (`add_server`): where you add the accessor and the hook call.
- `tests/sim/test_cache_events.gd:1-40`: the exact graph, LEVEL and `sim._sims["cache"]` access style to copy.
- `tests/sim/test_operations.gd:20-52`: provision-timing assertion style (`booting` list, `sim.operations`).
- `docs/02-core-loop.md:112-121` (times table), `docs/03-simulation-model.md:294-296`.

## Do
- `sim/components/component_sim.gd`: add three virtuals (static types!):
  - `func boot_ticks() -> int: return 60` — provisioning time, docs/02:116.
  - `func health_ticks() -> int: return 5` — LB detection delay; 0 = joins rotation straight after boot (docs/03:296).
  - `func on_server_joined() -> void: pass` — called by `Simulator.add_server` after the pool grew.
- Overrides: `CacheSim` -> `boot_ticks() 30`, `health_ticks() 0` (docs/02:117, docs/03:296). `QueueSim` and `WorkerSim` -> `boot_ticks() 45`, `health_ticks() 0` (docs/02:120).
- `CacheSim.on_server_joined()`: dilute warmth — a new server holds nothing cached, so the pool's warmth spreads: `if model.servers > 1: warmth *= float(model.servers - 1) / float(model.servers)` (after the +1, so 1->2 halves it).
- `sim/simulator.gd`: add public accessor
  `func component(id: String) -> ComponentSim:` returning `_sims.get(id)` (null when unknown; assign through a typed var), and in `add_server`, after `model.servers += 1`, call `_sims[id].on_server_joined()`.
- `sim/operations/provision_operation.gd`: add `var _boot := BOOT_TICKS` and `var _health := HEALTH_CHECK_TICKS`; in `start()`, read `var c: ComponentSim = sim.component(node)` and, when non-null, `_boot = c.boot_ticks()`, `_health = c.health_ticks()`. Replace `TOTAL_TICKS` uses with `_boot + _health` and the phase-switch `BOOT_TICKS` use with `_boot`. With `_health == 0` the existing structure already skips `health_check` (done_at == boot end). Do not delete the consts.
- Docs: extend the `**New cache**` row at `docs/03-simulation-model.md:296` to state: boots 30 s with no health check, then the new server joins cold — pool warmth spreads x (n-1)/n. Behavior must match the doc.

DECIDED: "with warmth 0" (AC1) means the new server contributes zero cached content, modeled as pool-wide dilution. Resetting pool warmth to 0 was rejected (only crashes reset warmth, docs/03 §7); leaving warmth untouched was rejected (docs/03:296 "adds little at first").

## Verify
- New file `tests/sim/test_provision_types.gd`, three tests, numbers hand-computed:
  1. `test_cache_provision_joins_after_30_ticks`: graph + LEVEL copied from `tests/sim/test_cache_events.gd:10-27` (drop the `events` key; curve 100, read_share 0.9, skew 0.0). `var cache: CacheSim = sim._sims["cache"]`. Queue `{"kind": "add_app", "node": "cache"}` before the first step. Tick-0 snapshot: `s.nodes["cache"]["booting"] == [30]` (30, not 65 — that is the AC1 timing). Steps 1..29: `sim.operations.size() == 1`; tick-29 snapshot `booting == [1]`; save `var w29: float = cache.warmth`. Step tick 30: `sim.operations.size() == 0`, `cache.model.servers == 2`, snapshot `booting == []`, rho `almost 90.0 / 100000.0` (90 reads, mu 50000, 2 servers). Warmth this tick (dilution wiring): `almost 0.5 * w29 + 0.001 * 90.0 * (1.0 - 0.125 * 0.5 * w29)` — tick 30 warms from the halved warmth, mass 0.125 at skew 0 (see `test_cache_events.gd:6-8`).
  2. `test_new_cache_server_joins_cold` (unit, copy `tests/sim/test_cache.gd:28-40` style): `var c := CacheSim.new({"size": "S"}, {"skew": 0.0})`; `c.warm(100.0)` -> warmth 0.1; `c.model.servers = 2`; `c.on_server_joined()`; assert warmth `almost 0.05` (1e-9).
  3. `test_queue_boots_in_45_ticks`: graph client->app(S)->db(M), app->queue, queue->worker; LEVEL `{"curve": [[0, 100.0], [300, 100.0]]}`. Queue `{"kind": "add_app", "node": "queue"}` before tick 0: tick-0 snapshot `s.nodes["queue"]["booting"] == [45]`; step 45 ticks total -> `sim.operations.size() == 0` and `sim._sims["queue"].model.servers == 2`. (No traffic through the queue is needed.)
- `factory test tests/sim/test_provision_types.gd`, then the full `factory gate` — `test_operations.gd`, `test_blue_green.gd` and `test_rolling_deploy.gd` must stay green (app path unchanged).

## Constraints
- Expected size: ~45 changed lines in 7 files + a ~60-line new test file. Much bigger -> stop and report.
- `sim/` stays pure (`RefCounted` only, no Node/randf); static types everywhere; no RNG added.
- New script gets a `.uid` from Godot import (`make test` does it) — commit both files.
- Don't touch: `rolling.gd`, `blue_green.gd`, `replica_sim.gd`, `game/`.

## Out of scope
- UI: the "+ server" button stays app-only in `game/build/component_node.gd`; adding components during a run is item 052.
- Renaming the `add_app` action kind.
- Replica behavior (task T2), per-server warmth refactor, cache warming curve changes.
