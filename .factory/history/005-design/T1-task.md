## Goal
A pure graph class that rejects cycles.
## Read first
- `docs/03-simulation-model.md:98-103`
## Do
- `sim/design.gd`: `class_name Design extends RefCounted`.
- `nodes: Dictionary` maps String id to `{type, size, count, config, position}`. `edges: Array` holds `[from_id, to_id]`.
- `add_node(id, type, props := {}) -> void` (defaults: size "S", count 1, config {}, position [0,0]), `remove_node(id)` (also removes its edges), `add_edge(from, to) -> String` ("" on success, else the reason), `remove_edge`, `downstream(id)`, `upstream(id)`, `topo_order() -> Array[String]`.
- Use Kahn's algorithm and break ties by insertion order.
- Types: `client, lb, app, cache, db, replica, queue, worker, cdn`.
## Verify
Add `tests/sim/test_design.gd`: `test_cycle_is_refused`, `test_duplicate_and_unknown_edges_are_refused`, `test_topo_order_respects_edges`.
## Constraints
- ~80 lines across 2 files. No scene types; store position as two floats.
