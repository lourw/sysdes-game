## Goal
Give `ProvisionOperation` the `health_check` phase between booting and rotation (docs/03:284 `"booting" -> "health_check" -> "in_rotation"`): a provisioned server costs money from the moment it is ordered and carries traffic only after the LB health check. AC2. T1 is merged: `sim/operations/operation.gd` and `sim/operations/provision_operation.gd` exist and drive add_app.

## Read first (only these; use the line ranges)
- `sim/operations/provision_operation.gd` (whole file): boot-only op you extend.
- `sim/operations/operation.gd` (whole file): base fields and hooks.
- `sim/simulator.gd` (`_advance_operations`, `_make_operation`, `add_running_cost`, `add_server`): how ops are driven; `boot_remaining` feeds the snapshot's `booting` list.
- `sim/components/lb_sim.gd:7` (`const HEALTH_CHECK_DELAY := 5`) and `:21-35`: the LB health-check semantics you mirror.
- `docs/03-simulation-model.md:284,294` (phases; "Provision node" row), `docs/02-core-loop.md:116` ("Boots, then the LB health check takes it into rotation").
- `tests/sim/test_simulator.gd:127-144` (`test_new_app_serves_after_60_ticks` — recompute to 65), `:147-161` (`test_booting_app_costs_money` — must stay green untouched: cost already starts at order time), `:163-187` (replay test, must stay green).
- `tests/sim/test_operations.gd`: your test style.

## Do
1. `sim/operations/provision_operation.gd`:
   - Add `const HEALTH_CHECK_TICKS := 5  # LB detection delay, same value as LbSim.HEALTH_CHECK_DELAY (docs/03:223)` and `const TOTAL_TICKS := BOOT_TICKS + HEALTH_CHECK_TICKS`.
   - Add `var _started_at := 0`; set it in `start(sim)` alongside `_done_at`.
   - Rewrite `advance(sim)` as a two-stage state machine. Compute `progress` from elapsed ticks first (never decreases, reaches 1.0 at rotation):
     ```gdscript
     func advance(sim: Simulator) -> void:
     	progress = clampf(float(sim.tick - _started_at) / float(TOTAL_TICKS), 0.0, 1.0)
     	if sim.tick < _done_at:
     		return
     	if phase == "booting":
     		phase = "health_check"
     		_done_at = sim.tick + HEALTH_CHECK_TICKS
     		return
     	phase = "in_rotation"
     	sim.add_server(node)
     	done = true
     ```
   - `boot_remaining(sim)` stays `_done_at - sim.tick` (counts down to rotation, spanning both phases) so the `booting` HUD list needs no change.
   - Update the file doc-comment to mention the health-check phase.
2. `tests/sim/test_simulator.gd:127-144`: rename to `test_new_app_serves_after_65_ticks` and recompute by hand for a 65-tick total: queued before tick 0 → tick 0 `booting == [65]`; ticks 0..64 run on 1 server (rho 400/300, backlog +100/tick), so tick 58 `booting == [7]`, tick 59 `booting == [6]` and `backlog == 6500.0`; tick 64 `booting == [1]`; tick 65 joins: `booting == []`, `rho == 400.0 / 600.0`, `backlog == 6300.0` (6500 − 200 drained).
3. `tests/sim/test_slice_level.gd:57-58`: update the comment "boot by t=60" → "boot by t=65" (assertion unchanged: the curve only outgrows one App S at t=100).
4. Do not touch `run_view.gd`, the game tests, or `_make_operation`: DECIDED — the action string stays `"add_app"` (the spec replaces the *mechanism*; the operation's `kind` field is `"provision"` per docs §7b).

## Verify
- Add `test_provision_phases` in `tests/sim/test_operations.gd`: queue `{"kind": "add_app", "node": "app"}` before tick 0 with the 400 req/s LEVEL; step once → op `phase == "booting"`, `s.nodes["app"]["booting"] == [65]`, `rho == 400.0 / 300.0`; step to tick 60 → `phase == "health_check"`, `booting == [5]`, still `rho == 400.0 / 300.0` (no capacity during health check); step to tick 64 → `booting == [1]`; step tick 65 → `sim.operations.is_empty()` and `rho == 400.0 / 600.0` (traffic only after the health check).
- Add `test_provision_progress_monotonic`: keep a direct `op` reference (`var op = sim.operations[0]` after the first step — RefCounted keeps it alive after the sim drops it); record `op.progress` after ticks 0, 30, 60 and 65; assert `0.0` at tick 0, strictly increasing across the four samples, and `== 1.0` after tick 65.
- Cost half of AC2: `test_booting_app_costs_money` (test_simulator.gd:147-161) must pass untouched — cite it in your report.
- `factory test tests/sim/test_operations.gd`, `factory test tests/sim/test_simulator.gd`, `factory test tests/sim/test_slice_level.gd`, then `factory gate`.

## Constraints
- Expected size: ~60 changed lines across 4 files. If much bigger, stop and report.
- No new simulator API; no `Snapshot`/`game/` changes; static types; `sim/` pure.
- Docs already prescribe this behavior — no doc edit needed.

## Out of scope
- Remove operation (T3), other operation kinds (deploy/failover/resize), cancel API, exposing phases on `Snapshot` or in the HUD, autoscaling.
