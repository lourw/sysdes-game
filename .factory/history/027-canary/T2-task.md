## Goal
Let the player halt a live canary deploy: traffic returns to the old version the same tick (blended mu restored to the pre-deploy value, the release is discarded). AC2. A halt is a one-tick Operation, like RemoveOperation.

## Read first (only these; use the line ranges)
- `sim/operations/canary.gd` (all, from T1): `_mu_old`, `_blend`, phases; you add `halt`.
- `sim/operations/remove_operation.gd` (all 18 lines): the done-at-start() op pattern to copy.
- `sim/simulator.gd:50-77` (`_apply_actions`, `_make_operation`): routing; live ops sit in the public `sim.operations` while `_apply_actions` runs.
- `tests/sim/test_canary_deploy.gd` (all, from T1): fixtures and tick timeline your tests extend.
- `docs/03-simulation-model.md:290-304` (Canary row), `docs/02-core-loop.md:130-132`: spec.

## Do
1. `sim/operations/canary.gd`: add
   `func halt(sim: Simulator) -> void`: `sim.set_mu(node, _mu_old)`; `phase = "halted"`; `progress = 0.0`; `done = true`. Comment: halting at a stage returns all traffic to the old version (docs/02:130-132); nothing was charged, so no un-billing.
2. New `sim/operations/halt_deploy.gd`: `class_name HaltDeploy extends Operation`.
   - `_init(node_id: String) -> void`: kind = "halt_deploy", node = node_id.
   - `start(sim: Simulator) -> void`: `for op: Operation in sim.operations:` if `op.node == node and op is CanaryDeploy:` call `op.halt(sim)`. Then `done = true`. No live canary on the node: log-only no-op.
3. `sim/simulator.gd` `_make_operation`: add a branch with the others:
   `elif str(action.get("kind", "")) == "halt_deploy": if _sims.has(id): return HaltDeploy.new(id)`.
4. `docs/03-simulation-model.md:300`: extend the Canary row cell (already notes the mixed pool from T1) with: `; a player halt_deploy restores the old mu the same tick`.

## Verify
- Add three tests to `tests/sim/test_canary_deploy.gd` (reuse its LEVEL and `_two_server_app`; same 0.3 release):
  - `test_halt_at_5_percent_returns_to_old`: queue deploy, step tick 1 (rho = 280/429, as in T1's test). Queue `{"kind": "halt_deploy", "node": "app"}`, step tick 2: `sim.operations.is_empty()` (halted canary and done halt both drop), rho back to exactly 400.0/600.0. Step to tick 10: rho still 400.0/600.0 (release never lands). `sim.action_log.size() == 2`, entries at ticks 1 and 2.
  - `test_halt_at_25_percent_returns_to_old`: step to tick 70 (inside stage 25: rho = 56/93), queue halt, step tick 71: rho exactly 400.0/600.0, operations empty.
  - `test_halt_after_done_is_log_only`: step to tick 131 (canary done, rho = 400.0*0.7/600.0), queue halt, step tick 132: rho still 400.0*0.7/600.0, `sim.operations.is_empty()`, action_log has 2 entries.
  - Cash: a halt adds no charge (burn stays 100/600 per tick; assert where convenient).
- `factory test tests/sim/test_canary_deploy.gd`, then `factory gate`.

## Constraints
- Expected size: ~60 changed lines across 4 files (halt_deploy.gd ~15 new, canary.gd +5, simulator.gd +3, docs 1 line, tests ~35). Much bigger: stop and report.
- sim/ stays pure (RefCounted only, no Node/get_tree); static types everywhere; no RNG.
- Commit the `.uid` file Godot writes next to halt_deploy.gd. Never call bare `godot`.
- Do not change T1's canary ramp timing, phases or blended-mu math.

## Out of scope
- Halting rolling or big-bang deploys (no CanaryDeploy found -> log-only).
- Automatic halt on a bad release / error_rate, blue-green rollback, redeploying after a halt (a new deploy action already does that).
- Any `game/` change: there is no deploy-strategy UI yet.
