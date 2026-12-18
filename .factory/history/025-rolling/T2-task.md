## Goal
Add `sim/operations/rolling.gd` (`RollingDeploy extends Operation`): each batch of
the node's server pool leaves the pool for one boot window and returns, so capacity
dips by exactly one batch at a time at no extra cost (AC1), and the release's effect
lands when the last batch is back (AC3). Wire the `deploy` player action.

## Read first (only these; use the line ranges)
- `docs/03-simulation-model.md:277-301`: §7b; the "Rolling deploy" row (line 298) is the spec.
- `docs/02-core-loop.md:123-131`: Rolling = Medium speed, None cost.
- `sim/operations/operation.gd` + `sim/operations/provision_operation.gd` (whole): base
  contract and the pattern to copy; reuse `ProvisionOperation.TOTAL_TICKS` (65).
- `sim/simulator.gd:50-70` (`_make_operation`): dispatch point; `sim/simulator.gd:110-136`
  (`add_server`, `_advance_operations`): helper style — ops are advanced the same step
  they start and auto-cancel when their node vanishes.
- `sim/release.gd` (merged T1): `Release.from_dict` / `apply_to`.
  `tests/sim/test_operations.gd:1-53`: test style, LEVEL shape, rho math.

## Do
1. `sim/simulator.gd`, next to `add_server` (~line 113), two public helpers doc-commented
   in `add_server`'s style: `move_servers(id: String, delta: int) -> int` does
   `_sims[id].model.servers += delta` and returns the new count (no cost change: a
   rolling dip is free, docs/02:128); `apply_release(id: String, release: Release)`
   calls `release.apply_to(_sims[id].model)`.
2. `sim/simulator.gd` `_make_operation`: after the `"remove"` branch add (T3 will
   extend this branch, so keep the shape):
   ```gdscript
   	elif str(action.get("kind", "")) == "deploy":
   		if _sims.has(id):
   			var rel: Dictionary = action.get("release", {})
   			if str(action.get("strategy", "")) == "rolling":
   				return RollingDeploy.new(id, Release.from_dict(rel),
   					int(action.get("batch", 1)))
   ```
3. Create `sim/operations/rolling.gd` as below (class comment cites docs/03:298 and
   docs/02:128, as the pattern files do). Batch 0 drains in `start()`; at `_due` the
   batch returns and the next goes out the same tick, so the dip never exceeds one batch.
   ```gdscript
   class_name RollingDeploy
   extends Operation
   const BATCH_TICKS := ProvisionOperation.TOTAL_TICKS  # window a fresh boot pays (docs/02:116)

   var _release: Release
   var _batch: int = 1
   var _total_batches: int = 0
   var _returned: int = 0       # batches back in the pool
   var _batch_started: int = 0  # tick the current batch went out
   var _due: int = 0            # tick the current batch comes back


   func _init(node_id: String, release: Release, batch: int) -> void:
   	kind = "deploy"
   	node = node_id
   	phase = "draining"
   	_release = release
   	_batch = maxi(1, batch)


   func start(sim: Simulator) -> void:
   	var servers: int = sim.move_servers(node, 0)  # read current pool size
   	_batch = clampi(_batch, 1, maxi(servers, 1))
   	sim.move_servers(node, -_batch)  # first batch drains now
   	_total_batches = int(ceil(float(servers) / float(_batch)))
   	_batch_started = sim.tick
   	_due = sim.tick + BATCH_TICKS


   func advance(sim: Simulator) -> void:
   	if sim.tick < _due:
   		if phase == "draining" and sim.tick > _batch_started:
   			phase = "booting"  # drained; rebooting the rest of the window
   		return
   	sim.move_servers(node, _batch)  # batch back in (docs/03:298)
   	_returned += 1
   	if _returned >= _total_batches:
   		sim.apply_release(node, _release)
   		phase = "in_rotation"
   		progress = 1.0
   		done = true
   		return
   	sim.move_servers(node, -_batch)  # next batch dips the same tick
   	phase = "draining"
   	_batch_started = sim.tick
   	_due = sim.tick + BATCH_TICKS
   	progress = float(_returned) / float(_total_batches)


   func boot_remaining(sim: Simulator) -> int:
   	return _due - sim.tick + (_total_batches - _returned - 1) * BATCH_TICKS
   ```

## Verify
Create `tests/sim/test_rolling_deploy.gd` (extends GutTest): copy LEVEL and the design
helper from `tests/sim/test_operations.gd:7-17`, but `"count": 2` on the app (2 × μ 300
= 600 capacity, $100/month) and add `"starting_cash": 1000.0, "revenue_per_request": 0.0,
"ticks_per_month": 600.0` to LEVEL. One test (batch 1 → 2 × 65 ticks), hand-computed:
- Tick 0 (no action): app rho ≈ 400.0/600.0.
- Queue `{"kind": "deploy", "node": "app", "strategy": "rolling", "batch": 1,
  "release": {"name": "v2.1", "cpu_reduction": 0.3}}`; step → tick 1: op live
  (`kind == "deploy"`, `phase == "draining"`), `booting == [130]`, rho ≈ 400.0/300.0.
- Ticks 2..130: rho stays ≈ 400.0/300.0 every tick; at tick 2 `phase == "booting"`;
  at tick 66 `booting == [65]` (batch swap; the dip stays one batch).
- Tick 131: `sim.operations.is_empty()`, `phase == "in_rotation"`, rho ≈ 400.0 * 0.7 / 600.0 — AC3.
- AC1 cost: `s.cash ≈ 1000.0 - 132.0 * 100.0 / 600.0` (= 978.0): exactly $100/month burn.
- `factory test tests/sim/test_rolling_deploy.gd` must pass, then the full gate.

## Constraints
- Expected size: ~55 lines rolling.gd + ~16 simulator.gd + ~55 test. Stop if much bigger.
- Static types; `sim/` pure; no charge/cost calls anywhere (rolling adds none).
- Commit the generated `sim/operations/rolling.gd.uid`.

## Out of scope
- Big-bang strategy (T3), blue-green/canary (docs/02:129-130), bad releases, rollback.
- No level-JSON or UI wiring; no snapshot fields; pool size changing mid-deploy.

## Assumptions
- DECIDED: a batch is out for `ProvisionOperation.TOTAL_TICKS` (60 boot + 5 health
  check, docs/02:116) — a restarted instance pays the same window as a fresh one.
- DECIDED: `batch` clamped to 1..pool size; batch == pool size zeroes capacity
  ("Bad on a hot system", docs/02:128 — the player's own fault, not an error).
- DECIDED: phases per docs/03:298 (draining 1 tick → booting → next batch → in_rotation);
  the release applies once at completion, since μ is per-pool.
