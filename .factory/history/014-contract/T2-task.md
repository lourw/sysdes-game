## Goal
Port Client and LB behavior to `ComponentSim` subclasses in `sim/components/` and register them. The simulator still runs its old tables (T3 switches it over), so these classes must reproduce `simulator.gd`'s numbers exactly.

## Read first (only these; use the line ranges)
- `sim/components/component_sim.gd` (whole file, ~35 lines): the base contract you extend
- `sim/components/registry.gd`: the `TYPES` const you fill in
- `sim/simulator.gd:137-159`: numbers to copy — client mu INF/base 0/cost 0; lb mu 50000 (any size)/base 0.001/cost 20
- `sim/traffic.gd:19-21`: `rate_at(tick)` that `ClientSim.source_rate` forwards to
- `tests/sim/test_components.gd`: the test file you extend

## Do
- Create `sim/components/client_sim.gd`: `class_name ClientSim extends ComponentSim`. In `_init(node, level)` call `super(node, level)`, then set `base_latency = 0.0`, `monthly_cost = 0.0`. Override `_mu(_node) -> float: return INF`. Override `is_source() -> true` and `source_rate(tick: int, traffic: Traffic) -> float: return traffic.rate_at(tick)`.
- Create `sim/components/lb_sim.gd`: `class_name LbSim extends ComponentSim`. `_mu` returns `50000.0` for every size; `_init` sets `base_latency = 0.001`, `monthly_cost = 20.0`.
- `sim/components/registry.gd`: `const TYPES := {"client": ClientSim, "lb": LbSim}`.

## Verify
- Extend `tests/sim/test_components.gd`:
  - client: `ComponentRegistry.create("client", {}, {"curve": [[0, 400.0], [300, 400.0]]})` → `is_source()` true; with `Traffic.new(level, 7)` (noise defaults 0), `source_rate(5, traffic) == 400.0`; `model.mu == INF`; `model.step(400.0)` → `rho == 0.0` and `throughput == 400.0` (infinite capacity)
  - lb: `ComponentRegistry.create("lb", {"size": "L"}, {})` → `model.mu == 50000.0` (size ignored), `base_latency == 0.001`, `monthly_cost == 20.0`; hand-computed: `model.step(25000.0).rho == 0.5`
- `factory test tests/sim/test_components.gd` must pass, then the full gate. Commit the `.uid` files for the new scripts.

## Constraints
- Expected size: ~55 lines across 3 files + 2 `.uid`. If much bigger, stop and report.
- Copy `_mu`-override style from `component_sim.gd`; static types everywhere; RefCounted purity.
- Don't touch: `sim/simulator.gd`, `sim/snapshot.gd`, `game/`.

## Out of scope
- AppSim/DbSim (next task), simulator loop rewrite, any Snapshot or doc change.
