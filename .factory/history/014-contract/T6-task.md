## Goal
Implement docs/03:175: the topological order is recomputed **only when the graph changes**. Give `Design` a change counter and make `Simulator` cache `_order` against it instead of relying on the one-shot `_init` computation. AC3.

## Read first (only these; use the line ranges)
- `docs/03-simulation-model.md:175`: the rule
- `sim/design.gd:11-48`: `add_node`/`remove_node`/`add_edge`/`remove_edge` — every graph mutation
- `sim/simulator.gd:25-37` (`_init`, `_order` set once at line 36) and `:75-76` (`step()` top): where the cached order lives post-T3
- `tests/sim/test_design.gd`: existing Design tests to extend

## Do
- `sim/design.gd`: add `var version: int = 0  # bumped on every real graph change` (after `edges`, line 8). Increment it in `add_node` and `remove_node`, in `add_edge` only after a successful append (do NOT increment on any early refusal — `"Unknown node"`, `"Self loop"`, `"Duplicate edge"`, the `"Only one primary database can take writes"` branch at lines 33-36 — nor after the cycle rollback at lines 38-40; the graph ends unchanged in all of them), and in `remove_edge` only when an edge was actually removed. The cycle check inside `add_edge` (line 38) reads `edges` directly and stays correct.
- `sim/simulator.gd`: add `var _order_version: int = -1` (with the other `_` vars, near `_order` at line 19). In `_init`, after `_order = design.topo_order()` (line 36), set `_order_version = design.version`. At the top of `step()` (after `_apply_actions()`, line 76):
  `if _design.version != _order_version:` → recompute `_order = _design.topo_order()`, `_order_version = _design.version`, and create `_models[id] = NodeModel.new(int(n.get("count", 1)), _mu(str(n["type"]), str(n.get("size", "S"))))` for any `design.nodes` id missing from `_models` (defensive: no action adds nodes yet; the `_order` loop at line 91 would crash on a model-less id).

## Verify
- Extend `tests/sim/test_design.gd` (hand-counted):
  - fresh `Design` → `version == 0`; after `add_node` → 1; after a successful `add_edge` → 2; after `remove_edge` → 3; after `remove_node` → 4
  - refused ops leave version unchanged: duplicate `add_edge`, self-loop, unknown-node `add_edge`, `remove_edge("nope", "x")`
  - a rejected cycle (`a→b`, `b→a` refused) leaves version unchanged
  - a refused second primary (`app→db1`, then `app→db2` refused by the new check) leaves version unchanged
- Extend `tests/sim/test_simulator.gd`:
  - after `sim.step()`, `sim._order_version == sim._design.version` (cache in sync; GUT may read these directly)
  - mid-run change: with `_one_app()`, `sim.step()`, then `d.add_node("extra", "lb")` + `d.add_edge("client", "extra")` + `d.add_edge("extra", "db")`, `sim.step()` → snapshot `nodes.has("extra")` and `sim._order_version == d.version`
- `factory test tests/sim/test_design.gd` and `factory test tests/sim/test_simulator.gd`, then the full gate (all earlier tests stay green).

## Constraints
- Expected size: ~10 lines `design.gd`, ~8 lines `simulator.gd`, ~30 test lines. If much bigger, stop and report.
- Mid-run-added nodes get no `_monthly` cost accounting (no action adds nodes yet) — do not invent one.
- Don't touch `game/`, `sim/components/`, docs (rule already in docs).

## Out of scope
- Per-tick full recompute of anything else, caching `downstream()`/`upstream()`, node-adding player actions, relaxing the single-primary rule.
