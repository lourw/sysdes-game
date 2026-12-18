## Goal
Implement the canary deploy strategy as a live Operation (docs/03:300, docs/02:130): the release ramps 5% -> 25% -> 100% of traffic, each stage one boot window, then the release lands fully. AC1.

## Model (decided; do not re-decide)
The node stays one pool. A canary weight w blends the per-server mu between old and new:
`mu = mu_old * (1 + w * (release.mu_multiplier() - 1.0))`.
Capacity is exactly the weighted old/new split (C = (1-w)*c*mu_old + w*c*mu_new). At w=1.0 restore `mu_old` first, then `sim.apply_release` so the final value is bit-identical to big-bang.
Stage weights 0.05 then 0.25; each stage lasts `ProvisionOperation.TOTAL_TICKS` (65 ticks, same window rolling uses). DECIDED: 65/stage because docs/02:130 calls canary the slowest strategy and 65 is the codebase's observation window. No extra cost: the canary rides the existing pool (rolling/big-bang also charge nothing).

## Read first (only these; use the line ranges)
- `sim/operations/operation.gd` (all 31 lines): base contract (kind/phase/progress/done, start/advance/boot_remaining).
- `sim/operations/rolling.gd` (all 56 lines): closest pattern - multi-window deploy with phases and boot_remaining.
- `sim/operations/big_bang.gd` (all 20 lines): how a release lands (`apply_release`).
- `sim/simulator.gd:60-77` (`_make_operation`): where to route strategy "canary"; `sim/simulator.gd:132-143` (`move_servers`/`apply_release`): accessor style to copy.
- `sim/release.gd` (all): `Release.from_dict`, `mu_multiplier()`.
- `tests/sim/test_big_bang.gd` (all 44 lines): test style, LEVEL and `_two_server_app` fixtures to copy.
- `docs/03-simulation-model.md:290-304`, `docs/02-core-loop.md:123-133`: spec.

## Do
1. New `sim/operations/canary.gd`: `class_name CanaryDeploy extends Operation`.
   - `const STAGE_TICKS := ProvisionOperation.TOTAL_TICKS`; `var _release: Release`; `var _mu_old: float`; `var _stage: int = 0`; `var _due: int = 0`.
   - `_init(node_id: String, release: Release) -> void`: kind = "deploy", node = node_id, phase = "canary_5", store release.
   - `start(sim)`: `_mu_old = sim.mu_of(node)`; blend 0.05; `progress = 0.05`; `_due = sim.tick + STAGE_TICKS`; NOT done.
   - `advance(sim)`: if `sim.tick < _due`: return. If `_stage == 0`: `_stage = 1`, blend 0.25, phase = "canary_25", progress = 0.25, `_due = sim.tick + STAGE_TICKS`. Else: `sim.set_mu(node, _mu_old)` then `sim.apply_release(node, _release)`; phase = "in_rotation", progress = 1.0, done = true.
   - `boot_remaining(sim) -> int`: `(_due - sim.tick)` plus `STAGE_TICKS` while `_stage == 0` (time until the release is fully in).
   - private `_blend(sim, w: float) -> void`: `sim.set_mu(node, _mu_old * (1.0 + w * (_release.mu_multiplier() - 1.0)))`.
2. `sim/simulator.gd`: add two tiny accessors next to `move_servers`, same comment style:
   `mu_of(id: String) -> float` returning `_sims[id].model.mu`, and `set_mu(id: String, value: float) -> void` setting it (comment: canary blends old/new mu, docs/03:300). Add to `_make_operation` after the big_bang line: `if str(action.get("strategy", "")) == "canary": return CanaryDeploy.new(id, Release.from_dict(rel))`.
3. `docs/03-simulation-model.md:300`: extend the Canary row cell with: `(sim: one mixed pool, per-server mu = (1-w) x mu_old + w x mu_new; each stage lasts one 65-tick window)`.

## Verify
- Add `tests/sim/test_canary_deploy.gd`: copy LEVEL and `_two_server_app` from `tests/sim/test_big_bang.gd` verbatim (app 2 x S: mu 300/server, capacity 600, burn 100/600 per tick; traffic 400). One test `test_canary_steps_5_25_100` with release `{"name": "v2.1", "cpu_reduction": 0.3}` (mult = 1/0.7), queued before the tick-1 step. Hand-computed:
  - tick 0: rho = 400.0/600.0.
  - tick 1: `sim.operations.size() == 1`, `op.kind == "deploy"`, `op.phase == "canary_5"`, `s.nodes["app"]["booting"] == [130]`, rho = 400.0/(600.0*(1.0+0.05*(1.0/0.7-1.0))) = 280/429 = 0.65268065 (capacity 600 x 143/140 = 4290/7).
  - tick 65: rho still 280/429. Tick 66: phase "canary_25", `booting == [65]`, rho = 400.0/(600.0*(1.0+0.25*(1.0/0.7-1.0))) = 56/93 = 0.60215054 (capacity 4650/7). Tick 130: rho still 56/93.
  - tick 131: `sim.operations.is_empty()`, rho = 400.0*0.7/600.0 = 7/15 (identical to big-bang's landed value).
  - cash at tick 131 (132 steps): 1000.0 - 132.0*100.0/600.0 = 978.0 exactly (canary costs nothing). `sim.action_log.size() == 1`, logged at tick 1. Use assert_almost_eq with 0.0001.
- `factory test tests/sim/test_canary_deploy.gd`, then `factory gate`.

## Constraints
- Expected size: ~105 changed lines across 4 files (canary.gd ~45 new, simulator.gd ~10, docs 1 line, test ~50). Much bigger: stop and report.
- sim/ stays pure (RefCounted only, no Node/get_tree); static types everywhere; no RNG at all.
- New scripts get a `.uid` file from the import the make/factory targets run; commit it with the script. Never call bare `godot`.

## Out of scope
- Halt/rollback (T2 adds it). Do not add a halt method or action kind.
- Any `game/` change: no deploy-strategy UI exists yet (grep confirms game/ never references big_bang/rolling).
- Bad releases / error_rate, auto-halt on errors, blue-green, guarding two concurrent deploys on one node.
