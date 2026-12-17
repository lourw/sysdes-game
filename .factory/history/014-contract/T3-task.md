## Goal
Rewire `Simulator` so the tick loop drives `ComponentSim` objects from `ComponentRegistry` — no type-string checks left in `simulator.gd`. Behavior must be identical: every existing simulator test passes unchanged.

## Read first (only these; use the line ranges)
- `sim/simulator.gd` (whole, 159 lines): the loop you are replacing
- `sim/components/component_sim.gd`: contract (`is_source`, `source_rate`, `is_sink`, `edge_multiplier`, `model`, `base_latency`, `monthly_cost`)
- `sim/components/registry.gd`: `ComponentRegistry.create(type_name, node, level)`
- `tests/sim/test_simulator.gd:35-67`: the unchanged-behavior tests (do not edit them)

## Do (all in `sim/simulator.gd`)
- Line 7: delete `const SINKS`.
- Line 17: `_models` becomes `_sims: Dictionary = {}  # id -> ComponentSim, one per node`.
- `_init` (29-34): `_sims[id] = ComponentRegistry.create(str(n["type"]), n, _level)`; `_monthly += float(_sims[id].monthly_cost) * float(int(n.get("count", 1)))`.
- `_apply_actions` (53): `_monthly += float(_sims[id].monthly_cost)`.
- `_advance_boots` (65): `_sims[id].model.servers += 1`.
- `step()` (81-88): drop the `share`/`amp` locals (AppSim owns amp). Traffic injection loop becomes: for each id in `_design.nodes`, `var src: ComponentSim = _sims[id]`; `if src.is_source(): incoming[id] = src.source_rate(snap.tick, _traffic); emitted += incoming[id]`.
- Forward pass (90-109): `var sim: ComponentSim = _sims[id]`; `var res: Dictionary = sim.model.step(float(incoming.get(id, 0.0)))`; `res["latency"] = sim.base_latency + float(res["wait"])`; unroutable check becomes `if not sim.is_sink(): errors += float(res["throughput"])`; edge rate becomes `var rate: float = split * sim.edge_multiplier(_sims[d])` (the `type == "app" and SINKS.has(...)` branch disappears).
- `_p99` (131): `_base(str(...))` → `float(_sims[id].base_latency)`.
- Lines 137-159: delete `_mu`, `_cost`, `_base` entirely.
- Update the header comment (3-5) to say the loop runs ComponentSims over the topological order.

## Verify
- `tests/sim/test_simulator.gd` and `tests/sim/test_slice_level.gd` pass **unchanged** — the refactor is behavior-preserving, so do not adjust their numbers.
- Add `test_simulator_has_no_type_checks` to `tests/sim/test_simulator.gd`: read the source with `FileAccess.get_file_as_string("res://sim/simulator.gd")` and assert it contains none of `"client"`, `"lb"`, `"app"`, `"db"`, `SINKS`, `_mu`, `_cost`, `_base`.
- `factory test tests/sim/test_simulator.gd`, then the full gate.

## Constraints
- Expected size: ~55 changed lines in 1 file + ~8 test lines. If much bigger, stop and report.
- Keep `_boots`, `_pending`, `action_log`, economy math and Snapshot shape untouched (additive changes come in T4).
- `make lint` (sim purity) must stay green. Don't touch `game/`, `sim/components/`, `sim/snapshot.gd`.

## Out of scope
- Response-time/backward pass (T4), topological-order caching (T6), new component types.
