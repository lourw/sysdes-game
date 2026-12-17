Status: done
Gate: PASS (lint, test)
## Changed
- `sim/design.gd`: added `var version: int = 0` (after `edges`). Bumped in `add_node` and `remove_node` (unconditional, per packet), in `add_edge` only after the cycle check passes (refusals — unknown node, self-loop, duplicate, cycle rollback — leave it untouched), and in `remove_edge` only when an edge was actually removed. The cycle check still reads `edges` directly, so it is unaffected.
- `sim/simulator.gd`: added `var _order_version: int = -1` next to `_order`; `_init` sets `_order_version = design.version` after computing `_order`. At the top of `step()` (after `_apply_actions()`): `if _design.version != _order_version:` recomputes `_order`, syncs `_order_version`, and defensively creates sims for any `design.nodes` id missing from `_sims` via `ComponentRegistry.create(str(n["type"]), n, _level)` (the packet's `_models[id] = NodeModel.new(..., _mu(...))` line is pre-T3 wording; `_sims`/registry is its current equivalent). No `_monthly` accounting for mid-run nodes, per packet.
- `tests/sim/test_design.gd`: two new tests (written first, seen failing on missing `version`).
- `tests/sim/test_simulator.gd`: two new tests (written first).
## Tests
- `test_version_tracks_graph_changes` in `tests/sim/test_design.gd`: hand-counted 0→1→2→3→4→5 across add_node/add_node/add_edge/remove_edge/remove_node.
- `test_refused_ops_leave_version_unchanged` in `tests/sim/test_design.gd`: duplicate, self-loop, unknown-node and cycle `add_edge` refusals plus `remove_edge("nope", "x")` never bump `version`.
- `test_order_cache_in_sync_after_step` in `tests/sim/test_simulator.gd`: `sim._order_version == sim._design.version` after `step()`.
- `test_mid_run_graph_change_recomputes_order` in `tests/sim/test_simulator.gd`: adding `extra` (lb) with `client→extra→db` mid-run shows up in the next snapshot and resyncs the cache.
## Follow-ups
- The packet's "Only one primary database can take writes" branch does not exist in `Design.add_edge` (nor any such rule in docs/), so the "refused second primary (`app→db1` then `app→db2`)" verify case could not be written — both edges currently succeed. If that rule is intended it needs its own task with docs wording.
- `remove_node` bumps `version` even for a nonexistent id (packet dictated unconditional bump); the only cost is one extra idempotent `topo_order()` call.
- Mid-run-added nodes are free (no `_monthly` contribution), per packet; revisit when a node-adding player action exists.
