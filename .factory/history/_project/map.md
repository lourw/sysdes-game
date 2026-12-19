> Merged so far: the sim core, all nine component types, level loading and validation, live operations including provisioning during a run, the economy with four business models, run scoring and the cause-chain debrief, the build editor and the run view (run and result stay on the canvas), and smoke mode for the web test. Files named in a packet or doc that are missing are PLANNED: the item that creates them has not merged yet.

## Stack
- Godot 4.x, GDScript with static types everywhere, Compatibility renderer, single-threaded web export
- Tests: GUT, vendored in `addons/gut/`, run headless. No package manager.

## Layout
- `sim/`: pure simulation logic. `RefCounted` classes only, no Node, SceneTree or `res://game`. Entry: `sim/simulator.gd`
- `sim/components/`: one `ComponentSim` subclass per type (client, lb, app, db, replica, cache, cdn, queue, worker), mapped from the type string in `registry.gd`
- `sim/operations/`: live operations on the `Operation` base: player ops `provision_operation.gd`, `remove_operation.gd`, `replica_sync_operation.gd`, deploys `rolling.gd`/`big_bang.gd`/`blue_green.gd`/`canary.gd`, `config_deploy.gd`, `halt_deploy.gd`; plus automatic `failover_operation.gd` (a crash on a DB Primary with `standby: true` promotes its standby)
- `game/`: scenes and UI. `game/main.gd` runs build → run → result with run and result overlaid on the build canvas, `game/build/` editor, `game/run/` run view, `game/design_store.gd` autosave, `game/smoke.gd` reports UI state to the browser test. Entry: `game/main.tscn`
- `data/levels/*.json`: levels
- `data/calibration.json`: prices, capacities and latencies with sources
- `tests/sim/`, `tests/game/`: GUT tests named `test_<subject>.gd`. `tests/helpers/player_input.gd`: real mouse and key input
- `web_tests/`: Playwright smoke test of the built web game (`make test-web`)
- `docs/`: the source of truth. `docs/03-simulation-model.md` specifies the sim, `docs/05-mvp-scope.md` the milestones

## Key contracts
- `Simulator`: `new(design, level: Dictionary, rng_seed)` runs on its own copy of the design (`live_design()`, read-only to callers), `queue_action(dict) -> String` returns "" or the refusal reason (kind, node, strategy and busy-node checks; a refused action never reaches `action_log`), `step() -> Snapshot`. Actions apply at the start of the next tick and go in `action_log`. Kinds handled in `_make_operation`: `add_app` (a server for any pooled type; a replica syncs instead of plain-booting), `add_node` (spawns a new component mid-run), `remove`, `deploy` (strategies `rolling`, `big_bang`, `blue_green`, `canary`), `config_deploy`, `halt_deploy`, `rollback`; unknown kinds are refused at queue time
- `Simulator.apply_release(id, Release)` lands a deploy's effect on the pool and records the last landed release per node for `rollback`; `apply_config_changes(...)` applies a config-deploy edge/config set atomically. Level `patches` bill their penalty at the deadline unless a landed release is tagged with them
- `ComponentSim` (`sim/components/component_sim.gd`): the tick loop calls only its methods, never a type string. Override `_mu`, `is_source`/`is_sink`, `forward_classes`, `outbound_shares`, `edge_multiplier`/`edge_static_fraction`, `unserved_fraction`, `warm`, or `report` (per-tick extras merged into the snapshot's node dict); crashes go through `crash()`/`revive()`, the single place `crashed` changes
- `Operation` (`sim/operations/operation.gd`): `start`, `advance` each tick, `boot_remaining`, `extra_load`, `on_cancelled`; `phase` and `done` carry progress. Change costs only through `Simulator.charge_running` / `remove_running`
- `Economy` (`sim/economy.gd`) settles every tick: cash += revenue − monthly/ticks_per_month − charges; `BusinessModel.create(model, client, level)` (`sim/business_models.gd`) picks one of four models (ads, ecommerce, marketplace, subscription); slow p95 lowers conversion; cash below 0 is sticky debt. The snapshot carries `cash`
- `Scorer.evaluate(snapshots, level)` judges a run against `targets` (p99 per 10-tick window, run-averaged error rate, final cash ≥ 0) and awards stars; `CauseChain.first_failing_window(...)`/`.explain(...)` find the root node of the first failing window. Both take Snapshot objects or their `to_dict()` form
- `Release` (`sim/release.gd`): a deployable change (`cpu_reduction`, `error_rate`, `patch`); `apply_to(model)` scales the pool, `undo()` powers rollback
- `NodeModel` (`sim/node_model.gd`): queueing math for one server pool, `step(rate, dt, cap)`
- `Design` (`sim/design.gd`): nodes by id plus `[from, to]` edges. `add_edge` returns "" or the refusal reason. `version` bumps on graph changes; `downstream(id)`/`upstream(id)` return cached shared neighbor lists
- `Snapshot` (`sim/snapshot.gd`): all the UI reads, never simulator internals
- `Level` (`sim/level.gd`) parses level JSON (`palette` may name any type in `registry.gd`), `LevelValidator.validate(data, path)` returns every error
- `Flow`, `Router`, `Endpoints`, `KeyBuckets`, `RequestMix`: per-class and per-bucket traffic helpers. The tick loop still moves one total req/s per edge and uses `Router` only for unroutable classes; `RequestMix` turns level endpoints into per-request read/write/job work, and upstream nodes forward only their static share to a CDN
- `Tracers` (p50/p95/p99) has its own RNG stream, so its draws never shift traffic noise
- `Events` (`sim/events.gd`): crash and degrade windows from level data, as pure functions of (id, tick)
- One tick is 1 simulated second. Playback runs 5 ticks per real second at 1x, counted by `SimClock` (`game/run/sim_clock.gd`)

## Key patterns (copy these)
- New component: subclass `ComponentSim` like `sim/components/cdn.gd`, register it in `registry.gd`, test like `tests/sim/test_cdn.gd`
- New live operation: follow `sim/operations/remove_operation.gd`, add its kind to `Simulator._make_operation` and `_action_reason`, test like `tests/sim/test_remove_operation.gd`

## Testing
- `make test` runs everything, `make test-file FILE=tests/sim/test_x.gd` runs one file, `make lint` checks `sim/` purity
- Sim tests use hand-computed numbers. End a sim test's graph in a `db`: an App with nothing downstream counts its traffic as errors
- UI tests instance the scene with `add_child_autofree` and perform player actions with `tests/helpers/player_input.gd`; copy `tests/game/test_player_input.gd`. Older tests such as `test_main_flow.gd` emit signals: don't copy that
- `make test-web` builds the web game and plays one loop in headless Chromium (`web_tests/smoke.mjs`); inside Godot `game/smoke.gd` (`--smoke`) only prints button positions, it never clicks

## Don't read
- `addons/gut/`, `.godot/`, `build/`, `docs/00-prior-art.md`