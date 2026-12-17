Status: done
Gate: PASS (lint, test)
## Changed
- `sim/design.gd`: new `Design extends RefCounted` — `nodes` dict (id -> {type, size, count, config, position}) and `edges` array of [from, to]; `add_node` (defaults size "S", count 1, config {}, position [0.0, 0.0]), `remove_node` (cascades edges), `add_edge` returning "" or a refusal reason (Unknown node / Self loop / Duplicate edge / Cycle), `remove_edge`, `downstream`, `upstream`, `topo_order` (Kahn's, ties broken by node insertion order; a short order signals a cycle).
- `tests/sim/test_design.gd`: three GUT tests covering AC1 and AC2.
## Tests
- `test_cycle_is_refused`: closing a cycle (incl. self-loop and a reversed edge in a diamond) returns a non-empty reason and leaves `edges` unchanged.
- `test_duplicate_and_unknown_edges_are_refused`: duplicate edge, unknown source, unknown target all refused; edge count unchanged.
- `test_topo_order_respects_edges`: every node lands after all its feeders, result is identical on repeated calls, and ties follow insertion order (exact array assert).
## Follow-ups
- `add_node` does not validate `type` against the nine allowed types (packet didn't require it); a validation pass could use a const list later.
- Cycle check in `add_edge` runs full `topo_order()` (O(V·E)); fine at MVP graph sizes, can be made incremental if build-mode input lags.
- Position stored as `[0.0, 0.0]` per the two-floats constraint; a later task may prefer Vector2 serialization for the save format.
