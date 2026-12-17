## Goal
Add the shared component contract `ComponentSim` and a type registry under `sim/components/`, so per-type behavior can move out of `simulator.gd` (docs/03 §"How components interact"). No simulator change yet — T2/T5 add the concrete types, T3 rewires the loop.

## Read first (only these; use the line ranges)
- `docs/03-simulation-model.md:120-136`: the contract this implements
- `sim/simulator.gd:137-159`: the `_mu`/`_cost`/`_base` tables — the base class defaults must match their fallbacks exactly
- `sim/node_model.gd:9-21`: `NodeModel` constructor called from `_init`
- `tests/sim/test_simulator.gd:1-17`: test style to copy

## Do
- Create `sim/components/component_sim.gd` (tabs, static types). This is the exact contract later tasks call — never a type-string check:

  class_name ComponentSim
  extends RefCounted
  ## Shared contract, docs/03 §"How components interact", scalar subset:
  ## one aggregated req/s rate, no request classes yet. The simulator loop
  ## calls only these methods, never a type string.

  var model: NodeModel  # queueing math for this node
  var base_latency: float = 0.01  # s, added to wait to report "latency"
  var monthly_cost: float = 0.0  # $/month per instance

  func _init(node: Dictionary, _level: Dictionary) -> void:
      model = NodeModel.new(int(node.get("count", 1)), _mu(node))

  func _mu(node: Dictionary) -> float:
      # fallback = simulator.gd's db-like table for unknown types
      return {"S": 500.0, "M": 1200.0, "L": 3000.0}.get(
          str(node.get("size", "S")), 1200.0)

  func is_source() -> bool:
      return false  # clients emit traffic

  func is_sink() -> bool:
      return false  # sinks complete a request

  func source_rate(_tick: int, _traffic: Traffic) -> float:
      return 0.0

  func edge_multiplier(_to: ComponentSim) -> float:
      return 1.0  # App overrides to carry DB units

- Create `sim/components/registry.gd`:

  class_name ComponentRegistry
  extends RefCounted
  ## type string -> ComponentSim script; unknown types get the base class.

  const TYPES := {}  # later tasks fill: "client": ClientSim, ...

  static func create(type_name: String, node: Dictionary,
      level: Dictionary) -> ComponentSim:
      var script: GDScript = TYPES.get(type_name, ComponentSim)
      return script.new(node, level)

- In `docs/03-simulation-model.md`, right after the contract code block (~line 130), add one sentence noting the current implementation is the scalar-rate subset (`model`, `base_latency`, `monthly_cost`, `is_source`, `source_rate`, `is_sink`, `edge_multiplier`) and that `accepts`/`process`/`max_concurrency` arrive with request classes. Doc and code change in the same commit (project rule).

## Verify
- Add `tests/sim/test_components.gd` (extends GutTest):
  - `ComponentRegistry.create("nope", {"size": "M", "count": 2}, {})` → `model.mu == 1200.0`, `model.servers == 2`, `base_latency == 0.01`, `monthly_cost == 0.0`, `is_source()`/`is_sink()` false, `edge_multiplier(any)` == 1.0
  - hand-computed: that model's `step(600.0)` → `rho == 0.25` (600/2400), `throughput == 600.0`
- `factory test tests/sim/test_components.gd` must pass, then the full gate (`factory test` does the `--import` step; commit the `.uid` files Godot writes next to the two new scripts)

## Constraints
- Expected size: ~80 new lines across 3 files + 2 `.uid`. If much bigger, stop and report.
- `sim/` stays pure: RefCounted only, no Node/get_tree/game refs. Static types everywhere.
- Don't touch: `sim/simulator.gd`, `sim/snapshot.gd`, `game/`.

## Out of scope
- Concrete component types (T2/T5), simulator rewrite (T3), Snapshot changes, Flow/request classes.
