Status: done
Gate: PASS (lint, test)
## Changed
- `sim/simulator.gd`: `_init` now stores `_design = design.duplicate_design()` and uses `_design` for the node loop, `topo_order()` and `version`; added `live_design() -> Design` with a comment that callers must treat it as read-only.
- `tests/sim/test_simulator.gd`: `test_mid_run_graph_change_recomputes_order` now edits and inspects `sim.live_design()` instead of the caller's design; expected numbers unchanged.
- `tests/sim/test_remove_operation.gd`: added the two regression tests (see below).
- `docs/03-simulation-model.md` §7b: added the sentence that a run works on a copy of the design it was launched with and the caller's object is never mutated (`live_design()` is the read-only view).

## Tests
- `test_run_leaves_the_callers_design_alone` in `tests/sim/test_remove_operation.gd`: client → apps a/b → db (plus unwired cache); after a `remove` of b and a big-bang `config_deploy` and two steps, `JSON.stringify(d.to_dict())` is byte-identical to before the run while `sim.live_design()` has no b. Failed before the fix (the run mutated the caller's design), passes after.
- `test_same_design_object_replays_identically` in `tests/sim/test_remove_operation.gd`: two runs on the same `d`, level, seed and a `remove` applied at tick 1 produce identical `JSON.stringify(step().to_dict())` for 5 ticks, including the first tick after the remove. Failed before the fix, passes after.

## Follow-ups
- `game/run/run_view.gd` passes its design into `Simulator.new` (the only `game/` caller). If the run UI reads graph facts off its own design object mid-run, it should switch to `sim.live_design()`; the packet put `game/` out of scope, so this was not checked or changed.
