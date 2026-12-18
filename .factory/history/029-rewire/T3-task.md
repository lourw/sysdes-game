## Goal
Add the `ConfigDeploy` operation: a queued, validated `config_deploy` action applies its edge + cache-pattern changes through the chosen rollout strategy — rolling dips pool capacity batch by batch and the changes land only when the last batch is back (AC1: "as instances roll over, not at once"); big bang lands at once. Plus the `_make_operation` dispatch and the docs table row.

## Read first (only these; use the line ranges)
- `sim/operations/rolling.gd` (whole file, 56 lines): copy its rhythm exactly — `BATCH_TICKS`, `start` drain, `advance` batch swap, `boot_remaining`. Your only substitution is `sim.apply_config_changes(...)` where it calls `sim.apply_release(...)`.
- `sim/operations/operation.gd` (whole file): the base contract (`start`/`advance`/`done`; an op finished inside `start()` is dropped the same tick).
- `sim/simulator.gd:73-84`: the `deploy` dispatch to mirror; `sim/simulator.gd` `apply_config_changes` (T2) returns "" or a reason.
- `tests/sim/test_rolling_deploy.gd:24-50`: test style and the exact tick math (queue after tick-0 step → op live tick 1, last batch back tick 131 for 2 servers, batch 1).
- `docs/03-simulation-model.md:298-301`: the §7b operation table rows.

## Do
- New file `sim/operations/config_deploy.gd`, `class_name ConfigDeploy extends Operation` (kind `"config_deploy"`), `_init(node_id: String, strategy: String, batch: int, add_edges: Array, remove_edges: Array, set_config: Dictionary)`.
  - `big_bang`: in `start()` call `sim.apply_config_changes(...)`; on "" set `phase = "in_rotation"`, `progress = 1.0`, `done = true` (on a non-"" — design raced since queue — set `phase = "failed"`, `done = true`, changes not applied).
  - `rolling`: `start`/`advance`/`boot_remaining` line-for-line like `RollingDeploy`, using `RollingDeploy.BATCH_TICKS`; when the last batch returns, `apply_config_changes` decides `"in_rotation"` vs `"failed"` as above (a failed apply still ends the op; it stays in `action_log`, so replays match).
  - Only these two strategies can reach the op: T1 refuses the rest at queue time.
- `sim/simulator.gd` `_make_operation`: add `elif` kind `"config_deploy"` → when `_sims.has(id)` return `ConfigDeploy.new(id, str(action.get("strategy", "rolling")), int(action.get("batch", 1)), action.get("add_edges", []), action.get("remove_edges", []), action.get("set_config", {}))`.
- `docs/03-simulation-model.md`: one table row after the Canary row (line 300): config deploy (rewiring) — edge and cache-pattern changes ride a rollout; rolling dips capacity one batch at a time and lands when the last batch returns, big bang lands at once; blue-green/canary are refused at queue because a graph fact cannot split across pools. The doc change is required (CLAUDE.md: docs are truth).

## Verify
- New file `tests/sim/test_config_deploy.gd` (copy LEVEL + the 2-server app builder from `tests/sim/test_rolling_deploy.gd:5-23`, graph client→app(S,2)→db plus unwired cache S; change set: add `[["app","cache"],["cache","db"]]`, remove `[["app","db"]]`, set_config `{"cache": {"pattern": "read-through"}}`):
  - `test_rolling_config_deploy_lands_at_end`: step tick 0; queue the change set, strategy `"rolling"`, batch 1; step → tick 1: `sim.operations.size() == 1`, `op.kind == "config_deploy"`, app snapshot `rho ≈ 400.0/300.0` (one batch out of the 600-req/s pool; compare with `assert_almost_eq` as in the rolling test), snapshot `edges.has("app>db")` true and `edges.has("app>cache")` false. Step to tick 66: edges still unchanged (changes do NOT land mid-roll). Step tick 131: `sim.operations.is_empty()`, `op.phase == "in_rotation"`, `edges.has("app>cache")` and `edges.has("cache>db")` true, `edges.has("app>db")` false, `(sim.component("cache") as CacheSim).pattern == "read-through"`, and app `rho ≈ 400.0/600.0` again (full pool back).
  - `test_big_bang_config_deploy_instant`: same graph/change set, strategy `"big_bang"`: after the first `step()` following the queue, snapshot edges already show `"app>cache"`/`"cache>db"` and no `"app>db"`; `sim.operations.is_empty()` (done in `start`).
- `factory test tests/sim/test_config_deploy.gd`, then `make test` + `make lint` (or `factory gate`).

## Constraints
- Expected size: ~55-line new operation file + ~8 lines dispatch + 1 doc row + ~60-line test. Much bigger → stop and report.
- Godot writes a `sim/operations/config_deploy.gd.uid` (and one for the test) on import — commit every `.uid` Godot creates (`make test` triggers the import).
- Static types everywhere; `sim/` pure; no randomness.
- Do not touch: `game/`, `sim/design.gd`, `CacheSim`, `rolling.gd`, the tick loop.

## Out of scope
- Blue-green/canary config deploys (refused by design), rollback of a config deploy, cost of config deploys (free, like rolling — docs/02:128), UI buttons, pausing/halting a config deploy.
