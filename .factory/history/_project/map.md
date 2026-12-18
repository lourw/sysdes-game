> Merged so far: the sim core, all nine component types, level loading, live operations, the build editor and the run view. Files named in a packet or doc that are missing are PLANNED: the item that creates them has not merged yet.

## Stack
- Godot 4.x, GDScript with static types everywhere, Compatibility renderer, single-threaded web export
- Tests: GUT, vendored in `addons/gut/`, run headless. No package manager.

## Layout
- `sim/`: pure simulation logic. `RefCounted` classes only, no Node, SceneTree or `res://game`. Entry: `sim/simulator.gd`
- `sim/components/`: one `ComponentSim` subclass per type (client, lb, app, db, replica, cache, cdn, queue, worker), mapped from the type string in `registry.gd`
- `sim/operations/`: live operations on the `Operation` base: player ops `provision_operation.gd`, `remove_operation.gd`, `replica_sync_operation.gd`, deploys `rolling.gd`/`big_bang.gd`/`blue_green.gd`/`canary.gd`, `config_deploy.gd`, `halt_deploy.gd`; plus automatic `failover_operation.gd` (a crash on a DB Primary with `standby: true` promotes its standby)
- `game/`: scenes and UI. `game/main.gd` runs build → run → result, `game/build/` editor, `game/run/` run view, `game/design_store.gd` autosave. Entry: `game/main.tscn`
- `data/levels/*.json`: levels
- `tests/sim/`, `tests/game/`: GUT tests named `test_<subject>.gd`. `tests/helpers/player_input.gd`: real mouse and key input
- `docs/`: the source of truth. `docs/03-simulation-model.md` specifies the sim, `docs/05-mvp-scope.md` the milestones

## Key contracts
- `Simulator`: `new(design, level: Dictionary, rng_seed)`, `queue_action(dict)`, `step() -> Snapshot`. Actions apply at the start of the next tick and go in `action_log`. Kinds handled in `_make_operation`: `add_app` (a server for any pooled type; a replica syncs instead of plain-booting), `remove`, `deploy` (strategies `rolling`, `big_bang`, `blue_green`, `canary`), `config_deploy`, `halt_deploy`, `rollback`; unknown kinds are only logged
- `Simulator.apply_release(id, Release)` lands a deploy's effect on the pool and records the last landed release per node for `rollback`; `apply_config_changes(...)` applies a config-deploy edge/config set atomically. Level `patches` bill their penalty at the deadline unless a landed release is tagged with them
- `ComponentSim` (`sim/components/component_sim.gd`): the tick loop calls only its methods, never a type string. Override `_mu`, `forward_classes`, `outbound_shares`, `warm`, or `report` (per-tick extras merged into the snapshot's node dict)
- `Operation` (`sim/operations/operation.gd`): `start`, `advance` each tick, `boot_remaining`, `extra_load`, `on_cancelled`; `phase` and `done` carry progress. Change costs only through `Simulator.charge_running` / `remove_running`
- `Release` (`sim/release.gd`): a deployable change (`cpu_reduction`, `error_rate`, `patch`); `apply_to(model)` scales the pool, `undo()` powers rollback
- `NodeModel` (`sim/node_model.gd`): queueing math for one server pool, `step(rate, dt, cap)`
- `Design` (`sim/design.gd`): nodes by id plus `[from, to]` edges. `add_edge` returns "" or the refusal reason. `version` bumps on graph changes
- `Snapshot` (`sim/snapshot.gd`): all the UI reads, never simulator internals
- `Level` (`sim/level.gd`) parses level JSON (`palette` may name any type in `registry.gd`), `LevelValidator.validate(data, path)` returns every error
- `Flow`, `Router`, `Endpoints`, `KeyBuckets`: per-class and per-bucket traffic helpers. The tick loop still moves one total req/s per edge and uses `Router` only for unroutable classes
- `Tracers` (p50/p95/p99) has its own RNG stream, so its draws never shift traffic noise
- `Events` (`sim/events.gd`): crash and degrade windows from level data, as pure functions of (id, tick)
- One tick is 1 simulated second. Playback runs 5 ticks per real second at 1x, counted by `SimClock` (`game/run/sim_clock.gd`)

## Key patterns (copy these)
- New component: subclass `ComponentSim` like `sim/components/cdn.gd`, register it in `registry.gd`, test like `tests/sim/test_cdn.gd`
- New live operation: follow `sim/operations/remove_operation.gd`, add its kind to `Simulator._make_operation`, test like `tests/sim/test_remove_operation.gd`

## Testing
- `make test` runs everything, `make test-file FILE=tests/sim/test_x.gd` runs one file, `make lint` checks `sim/` purity
- Sim tests use hand-computed numbers. End a sim test's graph in a `db`: an App with nothing downstream counts its traffic as errors
- UI tests instance the scene with `add_child_autofree` and perform player actions with `tests/helpers/player_input.gd`; copy `tests/game/test_player_input.gd`. Older tests such as `test_main_flow.gd` emit signals: don't copy that

## Don't read
- `addons/gut/`, `.godot/`, `build/`, `docs/00-prior-art.md`

## Project lessons
- The docs are the source of truth. If behavior must differ from them, update the doc in the same task.
- All randomness in `sim/` comes from a RandomNumberGenerator derived from the run seed. Global `randf()`/`randi()` break replays.
- New `class_name` scripts are only visible after `godot --headless --import`. The make targets do this; a bare godot call does not.
- Never create one node per traffic dot. All dots go through one MultiMeshInstance2D.
- Anything on the "Out of scope (later)" list in docs/05-mvp-scope.md needs an owner decision. Don't add it.
- Godot writes a `.uid` file next to each new script. Commit it with the script.
- Never test a player action by emitting its signal or calling its handler, and never write a packet that asks for it. Perform it with real mouse or key events (`tests/helpers/player_input.gd` once item 095 merges, `push_input` before that) and check the result. The wire bug (082) passed because the test emitted `connection_request` with the same wrong arguments the handler expected. Every new player action needs such a test. Verifiers: fail a task that breaks this rule, even if its packet allows it.