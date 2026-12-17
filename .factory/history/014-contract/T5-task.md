## Goal
Port App and DB (and the `replica` sink alias) to `ComponentSim` subclasses and register them, including the two type special-cases the simulator does today: the App→DB unit amplification and the "sinks complete a request" rule.

## Read first (only these; use the line ranges)
- `sim/components/component_sim.gd` and `sim/components/lb_sim.gd`: base contract + subclass pattern from T2
- `sim/simulator.gd:81-82` (`amp = share + 3*(1-share)` from `read_share`), `sim/simulator.gd:99-107` (sink + amp usage), `sim/simulator.gd:137-155` (mu/cost tables)
- `tests/sim/test_components.gd`: the test file you extend

## Do
- Create `sim/components/app_sim.gd`: `class_name AppSim extends ComponentSim`.
  - `var _amp: float = 1.0`; in `_init(node, level)` after `super(node, level)`: `base_latency = 0.02`; `monthly_cost = {"S": 50.0, "M": 100.0, "L": 200.0}.get(str(node.get("size", "S")), 50.0)`; then `var share: float = float(level.get("read_share", 1.0))` and `_amp = share + 3.0 * (1.0 - share)` (same formula as simulator.gd:82).
  - `func _mu(node) -> float: return {"S": 300.0, "M": 700.0, "L": 1500.0}.get(str(node.get("size", "S")), 300.0)`.
  - `func edge_multiplier(to: ComponentSim) -> float: return _amp if to.is_sink() else 1.0`.
- Create `sim/components/db_sim.gd`: `class_name DbSim extends ComponentSim`. `_mu` = `{"S": 500.0, "M": 1200.0, "L": 3000.0}.get(size, 1200.0)`; `base_latency = 0.01`; `monthly_cost = {"S": 150.0, "M": 300.0, "L": 600.0}.get(size, 300.0)`; `is_sink() -> true`.
- `registry.gd`: add `"app": AppSim, "db": DbSim, "replica": DbSim` to `TYPES` (replica reuses DbSim — same tables today via the fallback).

## Verify
- Extend `tests/sim/test_components.gd` (hand-computed):
  - app: `create("app", {"size": "S"}, {"read_share": 0.9})` → `model.mu == 300.0`, `base_latency == 0.02`, `monthly_cost == 50.0`; amp = 0.9 + 3×0.1 = **1.2**: `edge_multiplier(create("db", {"size": "M"}, {})) == 1.2`, `edge_multiplier(create("lb", {}, {})) == 1.0`; with `read_share` absent, `edge_multiplier(db) == 1.0`
  - app load: that app S model `step(400.0).rho == 400.0 / 300.0`
  - db: `create("db", {"size": "M"}, {})` → `mu == 1200.0`, `base_latency == 0.01`, `monthly_cost == 300.0`, `is_sink()`; `create("replica", {"size": "S"}, {})` → `is_sink()` and `mu == 500.0`
- `factory test tests/sim/test_components.gd` must pass, then the full gate. Commit new `.uid` files.

## Constraints
- Expected size: ~60 lines across 3 files + 2 `.uid`. If much bigger, stop and report.
- Static types; RefCounted purity; don't touch `sim/simulator.gd`, `sim/snapshot.gd`, `game/`.

## Out of scope
- Simulator loop rewrite (T3), response-time backward pass (T4), cache/queue/worker types.
