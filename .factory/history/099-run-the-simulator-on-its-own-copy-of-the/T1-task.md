## Goal
The simulator owns its design. Callers read the live graph through a method.
## Read first (only these)
- `sim/simulator.gd` (`_init`): stores `design` and loops over its nodes
- `sim/design.gd` (`duplicate_design`): the deep copy to use
- `tests/sim/test_simulator.gd` (`test_mid_run_graph_change_recomputes_order`): edits the caller's design mid-run
- `tests/sim/test_remove_operation.gd`: helpers and style
- `tests/sim/test_config_deploy.gd`: helpers and style
## Do
- In `_init`, set `_design = design.duplicate_design()` and use `_design` for the node loop, `topo_order()` and `version`.
- Add `func live_design() -> Design`, with a comment that callers must treat it as read-only.
- Tests that edit or inspect the caller's design to see live changes must use `sim.live_design()` instead. Don't change their expected numbers.
- In `docs/03-simulation-model.md` section 7b, add one sentence: a run works on a copy of the launch design.
## Verify
- Add `test_run_leaves_the_callers_design_alone` in `tests/sim/test_remove_operation.gd`: client wired to apps a and b, both wired to db. Keep `JSON.stringify(d.to_dict())`, queue a `remove` of b and a big-bang `config_deploy`, step twice, and assert the text is unchanged while `sim.live_design()` has no b.
- Add `test_same_design_object_replays_identically` there: run twice from the same `d` with a `remove` at tick 1, and compare `JSON.stringify(step().to_dict())` for 5 ticks.
- The full gate must pass.
## Constraints
- Expected size: ~15 changed lines plus tests. Don't touch `game/`.
