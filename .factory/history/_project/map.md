> Sim core, build editor and run view are merged (items 004-008). Files named below that are missing are PLANNED: the item that creates them has not merged yet.

## Stack
- Godot 4.x, GDScript with static types everywhere, Compatibility renderer, single-threaded web export
- Tests: GUT, vendored in `addons/gut/`, run headless. No package manager.

## Layout
- `sim/`: pure simulation logic. `RefCounted` classes only, no Node, SceneTree or `res://game`. Entry: `sim/simulator.gd`
- Component behavior is type strings (`client`/`lb`/`app`/`db`; sinks `db`/`replica`) in `simulator.gd`'s `_mu`/`_cost` tables — no per-type scripts. `sim/curve.gd`: static `TrafficCurve.sample(curve, tick)`
- `game/`: scenes and UI. `game/build/` editor (four component types), `game/run/` run view, later `brief/`, `debrief/`, `story/`, `codex/`. Entry: `game/main.tscn`
- `data/`: levels (`data/levels/*.json`), `data/calibration.json`, codex and intro text. Still empty: levels are passed as Dictionaries today
- `tests/sim/`, `tests/game/`: GUT tests named `test_<subject>.gd`
- `docs/`: the source of truth. `docs/03-simulation-model.md` specifies the sim, `docs/05-mvp-scope.md` the milestones

## Key contracts
- `Design` (`sim/design.gd`): nodes by id plus `[from, to]` edges. `add_edge` returns "" or the refusal reason
- `NodeModel` (`sim/node_model.gd`): queueing math for one server pool, `step(rate, dt) -> Dictionary`
- `Simulator` (`sim/simulator.gd`): `new(design, level, rng_seed)`, `queue_action(dict)`, `step() -> Snapshot`
- `Snapshot` (`sim/snapshot.gd`): what the UI reads. The UI never reads simulator internals
- Player actions are dictionaries, applied at the start of the next tick and appended to `action_log`
- One tick is 1 simulated second. Playback runs 5 ticks per real second at 1x, counted by `SimClock` (`game/run/sim_clock.gd`)

## Testing
- `make test` runs everything, `make test-file FILE=tests/sim/test_x.gd` runs one file, `make lint` checks `sim/` purity
- Sim tests use hand-computed numbers. UI tests instance the scene with `add_child_autofree` and emit signals directly

## Don't read
- `addons/gut/`, `.godot/`, `build/`, `docs/00-prior-art.md`