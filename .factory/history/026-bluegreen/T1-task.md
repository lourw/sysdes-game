## Goal
Add the blue-green deploy operation (docs/03:299, docs/02:129): provisioning a second pool doubles the fleet's running cost until the old pool retires, capacity never dips, and the release switches over to the new pool in one tick. New file `sim/operations/blue_green.gd` plus dispatch and a test.

## Read first (only these; use the line ranges)
- `docs/03-simulation-model.md:299`: the blue-green row — second pool at full cost, LB moves 100% of traffic in one tick, rollback = switch back.
- `docs/02-core-loop.md:123-133`: strategy table (blue-green: fast switch, 2x fleet cost, instant rollback).
- `sim/operations/rolling.gd` (whole file): the deploy-Operation pattern to copy — `kind = "deploy"`, phase strings, `start`/`advance`/`boot_remaining`, use of `sim.move_servers`/`sim.apply_release`.
- `sim/operations/provision_operation.gd` (whole file): the charge/refund pattern — `sim.charge_running` at `start`, `sim.remove_running(node, _charged)` in `on_cancelled`.
- `sim/simulator.gd:60-78` (`_make_operation`): where strategy strings map to Operations; add `blue_green` next to `rolling`/`big_bang`.
- `sim/simulator.gd:80-100` (`charge_running`/`remove_running`): each call bills/returns ONE server's monthly cost; loop once per server.
- `sim/simulator.gd:137-161` (`_advance_operations`): a new op is `advance`d on the same tick it started; `done` ops drop out; ops whose node vanished get `on_cancelled`.
- `tests/sim/test_rolling_deploy.gd` (whole file): the LEVEL dict, `_two_server_app()` graph and rho/cash assertion style to copy exactly.

## Model (how the abstract pools map to this codebase)
The sim has one server pool per node; the "second pool" is modeled as a cost and a timing window, which is all the aggregate model can observe:
- `start()`: read pool size N via `sim.move_servers(node, 0)`; bill N green servers with N × `sim.charge_running(node)` (accumulate into `_charged`). Fleet cost doubles from this tick. Phase `"booting"`. `_switch_at = sim.tick + ProvisionOperation.TOTAL_TICKS` (the green pool pays the same 65-tick boot+health-check window as a provision).
- `advance()` before `_switch_at`: just update `progress`; nothing is removed from the pool, so capacity never dips (AC1).
- At `sim.tick == _switch_at`: `sim.apply_release(node, _release)` — the release's mu lands this tick, i.e. 100% of traffic is on the green pool in one tick (AC2). Phase `"switched"`. `_retire_at = sim.tick + RETIRE_TICKS`.
- At `sim.tick >= _retire_at`: `sim.remove_running(node, _charged)` (old pool retires, cost back to 1x), phase `"in_rotation"`, `progress = 1.0`, `done = true`.
- `const RETIRE_TICKS := 30` — bake window between switch and retire; it is the rollback window T2 uses and the point where AC1's doubling ends. DECIDED: 30 ticks, a placeholder in docs/03 §9 style; comment it as tunable.
- `boot_remaining(sim)`: `_switch_at - sim.tick` while booting (traffic joins green then), `-1` after the switch.
- `on_cancelled(sim)`: `sim.remove_running(node, _charged)` — same guard-free call as ProvisionOperation (remove_node_now already refunded the whole bucket if the node is gone).
- `_init(node_id: String, release: Release)`: `kind = "deploy"`, `node = node_id`, `phase = "booting"`.

## Do
- Create `sim/operations/blue_green.gd`: `class_name BlueGreenDeploy extends Operation`, per the model above. Static types everywhere.
- `sim/simulator.gd` `_make_operation`: inside the `deploy` branch add
  `if str(action.get("strategy", "")) == "blue_green": return BlueGreenDeploy.new(id, Release.from_dict(rel))`.
- Create `tests/sim/test_blue_green.gd` with the test below (copy LEVEL and `_two_server_app()` verbatim from `tests/sim/test_rolling_deploy.gd`).

## Verify
- Add test `test_blue_green_doubles_cost_and_switches_in_one_tick` in `tests/sim/test_blue_green.gd`. Hand-computed numbers (App S = $50/mo × 2 servers, burn 100/600 per tick at 1x; capacity 600; curve flat 400 req/s):
  - `sim.step()` tick 0: rho ≈ 400/600; burn 1x.
  - Queue `{"kind": "deploy", "node": "app", "strategy": "blue_green", "release": {"name": "v2.1", "cpu_reduction": 0.3}}`; tick 1 snapshot: op live, `phase == "booting"`, `s.nodes["app"]["booting"] == [65]`, rho still ≈ 400/600, and the cash delta from tick 0 is exactly 2 × 100/600 (fleet doubled, AC1).
  - Loop ticks 2..65: rho ≈ 400/600 every tick (never dips) and each cash delta is exactly 200/600.
  - Tick 66 (`_switch_at` = 1+65): rho ≈ 400.0 * 0.7 / 600.0 — the release landed in one tick (AC2); delta still 200/600 (both pools paid, old not yet retired).
  - Ticks 67..95 (`_retire_at` = 66+30): delta stays 200/600.
  - Tick 96: `sim.operations.is_empty()`, `phase == "in_rotation"`, rho stays ≈ 400.0 * 0.7 / 600.0, and the cash delta from tick 95 is back to 100/600 (old pool retired).
  - End with the total: at tick 96 cash ≈ 1000.0 − (100.0 + 95.0 * 200.0 + 100.0) / 600.0.
- Also test the cancel path `test_blue_green_cancelled_refunds`: queue the deploy, step 3 ticks (burn 2x), then queue `{"kind": "remove", "node": "app"}` and step once — app burn stops entirely and no error is raised (on_cancelled + remove_node_now bucket guard).
- `factory test tests/sim/test_blue_green.gd` must pass, then the full gate (`factory test`, `factory gate`).

## Constraints
- Expected size: ~70 changed lines across 3 files (new `blue_green.gd` ≈ 50, `simulator.gd` +2, test ≈ 55). Godot writes `blue_green.gd.uid` — commit it too (`make test` imports it).
- `sim/` stays pure RefCounted; no `randf()`/`randi()`; static types everywhere.
- Do not touch `game/`, level JSON, or the validator; no UI wiring.
- Costs change only via `charge_running`/`remove_running`; the release only via `sim.apply_release`.

## Out of scope
- Rollback (T2 adds `rollback()` and the `"rollback"` action kind — do NOT add it here).
- Per-pool traffic accounting, separate green `NodeModel`, bad-release error rates, canary/big-bang changes.
