## Goal
Add `sim/operations/big_bang.gd` (`BigBangDeploy extends Operation`): every instance
of the node switches to the release in one tick — no capacity dip, no extra cost, all
traffic on the new version immediately (AC2; docs/02:127). Wire the `big_bang` strategy
into the `deploy` action branch T2 added.

## Read first (only these; use the line ranges)
- `docs/02-core-loop.md:123-131`: Big bang = Instant, cost None, 100% of traffic flips.
- `docs/03-simulation-model.md:298-301`: §7b rows for big switch and bad release.
- `sim/operations/remove_operation.gd` (whole): the done-in-`start()` pattern to copy.
- `sim/simulator.gd:60-75`: the `"deploy"` branch T2 added; extend it.
- `sim/simulator.gd:110-125`: `apply_release` helper (T2) — call it, don't touch `_sims`.
- `sim/release.gd`: `Release.apply_to` semantics (μ ×= 1/(1 − cpu_reduction)).
- `tests/sim/test_remove_operation.gd:1-36`: test style (cash burn math) to copy.

## Do
1. Create `sim/operations/big_bang.gd`:
   ```gdscript
   class_name BigBangDeploy
   extends Operation
   ## Big-bang deploy (docs/02:127): every instance switches to the release
   ## in one tick — no capacity dip, no extra cost; a bad release would hit
   ## 100% of traffic (docs/03:301). Done at start(), like RemoveOperation.

   var _release: Release


   func _init(node_id: String, release: Release) -> void:
   	kind = "deploy"
   	node = node_id
   	phase = "in_rotation"
   	_release = release


   func start(sim: Simulator) -> void:
   	sim.apply_release(node, _release)
   	progress = 1.0
   	done = true
   ```
2. `sim/simulator.gd` `_make_operation`: inside the `"deploy"` branch, after the
   `"rolling"` line, add:
   ```gdscript
   			if str(action.get("strategy", "")) == "big_bang":
   				return BigBangDeploy.new(id, Release.from_dict(rel))
   ```
   Unknown strategies stay log-only (return null), as before.

## Verify
Create `tests/sim/test_big_bang.gd` (extends GutTest). Copy LEVEL and the design
helper from `tests/sim/test_rolling_deploy.gd` (app S `"count": 2`: 2 × μ 300 = 600
capacity, $100/month; LEVEL with `"starting_cash": 1000.0, "revenue_per_request": 0.0,
"ticks_per_month": 600.0`). One test, hand-computed:
- Tick 0 (no action): app rho ≈ 400.0/600.0; cash ≈ 1000.0 − 100.0/600.0.
- Queue `{"kind": "deploy", "node": "app", "strategy": "big_bang",
  "release": {"name": "v2.1", "cpu_reduction": 0.3}}`; step → tick 1 (AC2, one tick):
  - `sim.operations.is_empty()` — instant, like remove (done in start()).
  - rho ≈ 400.0 * 0.7 / 600.0 (= 0.466667): both servers on μ 300/0.7 the same tick;
    never a dip (no intermediate rho 400/300 snapshot exists).
  - `sim.action_log.size() == 1` and logged at tick 1.
- Step tick 2: rho still ≈ 400.0 * 0.7 / 600.0 (effect persists) and
  cash ≈ 1000.0 − 3.0 * 100.0 / 600.0 (burn unchanged: no deploy cost).
- `factory test tests/sim/test_big_bang.gd` must pass, then the full gate.

## Constraints
- Expected size: ~20 lines big_bang.gd + 2 simulator.gd + ~40 test. Stop if much bigger.
- Static types; `sim/` pure; no charge/cost calls (big bang adds none, docs/02:127).
- Commit the generated `sim/operations/big_bang.gd.uid`.

## Out of scope
- Blue-green/canary deploys (docs/02:129-130), bad releases / error_rate, rollback
  (a rollback is just another deploy later), UI wiring, level JSON.
- No validation of unknown strategy values beyond the existing log-only behavior.

## Assumptions
- DECIDED: the op completes in `start()` (mirroring RemoveOperation), so the switch
  is visible in the same tick the queued action applies — the literal "one tick".
- DECIDED: `phase` is `"in_rotation"` from the start (the pool never leaves rotation).
