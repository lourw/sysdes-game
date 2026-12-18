## Goal
Instant rollback for the blue-green deploy (docs/03:299 "Rollback = switch back", docs/02:133): while the old pool has not retired, a `{"kind": "rollback"}` action puts 100% of traffic back on the old release in one tick and stops paying for the green pool. Builds on T1's `sim/operations/blue_green.gd`.

## Read first (only these; use the line ranges)
- `docs/03-simulation-model.md:299`: blue-green row — rollback = switch back.
- `sim/operations/blue_green.gd` (whole file, from T1): phases `"booting"` → `"switched"` (switch at `_switch_at`) → old pool retires at `_retire_at`; `_charged`, `_release`, `sim.apply_release` usage.
- `sim/release.gd` (whole file): `apply_to(model)` multiplies `model.mu` by `1/(1 - cpu_reduction)`; `Release.new(name, r)` ctor.
- `sim/simulator.gd:50-78` (`_apply_actions`/`_make_operation`): every queued action is logged; returning null from `_make_operation` means "log-only" — the rollback dispatch relies on that.
- `tests/sim/test_blue_green.gd` (from T1): copy its LEVEL, `_two_server_app()` and rho/cash-delta style.

## Model
The release's only observable effect is `model.mu` (capacity = servers × mu). "Switching back in one tick" = the mu change is undone the tick the action applies, and the green pool's billing (`_charged`) is refunded the same tick. Before the switch the release was never applied, so rollback there just refunds and cancels — traffic never left the old pool.

## Do
- `sim/release.gd`: add
  `func undo() -> Release:` returning `Release.new("undo:" + release_name, -cpu_reduction / (1.0 - cpu_reduction))` with a one-line comment: applying it multiplies mu by `1 - cpu_reduction`, exactly reversing `apply_to` (verify: 1/(1−(−r/(1−r))) = 1−r).
- `sim/operations/blue_green.gd`: add
  `func rollback(sim: Simulator) -> void`:
  - if `phase == "switched"` (or later but not done): `sim.apply_release(node, _release.undo())` — traffic back on the old release this tick.
  - refund once: `sim.remove_running(node, _charged)`; `_charged = 0.0`; `phase = "rolled_back"`; `done = true`.
  - Called at most once per op (see dispatch); `on_cancelled` then finds `_charged == 0.0` and double-refunds nothing.
- `sim/simulator.gd` `_make_operation`: add a branch
  `elif str(action.get("kind", "")) == "rollback":` — walk `operations`, cast each to `BlueGreenDeploy`, and for the first one with `node == id` and not `done`, call `bg.rollback(self)`; `return null` either way (unknown target = log-only, replay-safe because the action is still in `action_log`).

## Verify
- Add to `tests/sim/test_blue_green.gd` (numbers as in T1: burn 1x = 100/600 per tick, 2x = 200/600; rho 1x = 400/600, on new release = 400.0 * 0.7 / 600.0; switch at tick 66, retire at tick 96):
  - `test_rollback_after_switch`: queue the blue_green deploy at tick 0 (applies tick 1); step to tick 66, assert rho ≈ 400.0 * 0.7 / 600.0; queue `{"kind": "rollback", "node": "app"}` at tick 70; tick 71 snapshot: rho is back to ≈ 400/600 in this single tick (AC2), `sim.operations.is_empty()`, op `phase == "rolled_back"`, and the cash delta from tick 70 is back to 100/600 (green refunded). Step to tick 100: rho and 1x burn unchanged (old pool never retired, no double refund).
  - `test_rollback_during_boot`: queue deploy; at tick 5 queue rollback; tick 6: op gone, `phase == "rolled_back"`, rho stays ≈ 400/600 forever (release never applied), cash delta back to 100/600 from tick 6.
  - `test_rollback_after_retire_is_log_only`: step to tick 97 (op retired in T1's flow), queue rollback, step once: `action_log` grew by 1, rho stays ≈ 400.0 * 0.7 / 600.0, cash delta unchanged at 100/600, no crash.
- `factory test tests/sim/test_blue_green.gd` must pass, then the full gate (`factory test`, `factory gate`).

## Constraints
- Expected size: ~45 changed lines across 3 files. If it's much bigger, stop and report.
- `sim/` stays pure; static types everywhere; no new files, no `.uid` changes.
- Costs change only via `charge_running`/`remove_running`; mu only via `sim.apply_release`.
- Do not touch `game/`, other operations, or T1's phase timings.

## Out of scope
- Rolling back rolling/big-bang deploys; rollback as its own deploy with a strategy; bad-release error rates; UI buttons for rollback.
