## Goal
The count on an app node must follow the servers that finish booting. Snapshots still don't carry that number.

## Read first (only these; use the line ranges)
- `sim/simulator.gd` (`step`, lines 341-455): fills `res["healthy"]` and `res["booting"]` per node at lines 412-413; the loop variable `sim: ComponentSim` carries the live count at `sim.model.servers` (there is no `_models` map anymore — the sim loop drives ComponentSims)
- `tests/sim/test_simulator.gd` (`test_new_app_serves_after_65_ticks`, lines 127-150): the boot timeline — 60-tick boot + 5-tick LB health check, server joins at the start of tick 65
- `game/build/component_node.gd` (`show_metrics`, lines 42-58): the display; `set_count` (73-76) clamps to 20
- `tests/game/test_hud.gd` (`test_show_metrics_tints_by_state`, lines 33-44): test style
- `docs/03-simulation-model.md:212`: the list of per-node values

## Do
- In `step`'s forward loop, set `res["servers"] = sim.model.servers` next to `res["healthy"]` (line 412). `_advance_operations()` already ran this tick, so the count is the live pool; nothing lands in the snapshot the tick it starts. It reaches `to_dict` automatically — no `snapshot.gd` change.
- In `show_metrics`, when the node has a `_count_label` and the metrics have `servers`, write it to the label directly. Don't call `set_count`: it clamps to 20 and changes the build-mode count.
- Add `servers` to the list in the doc.

## Verify
- Extend `test_new_app_serves_after_65_ticks`: `assert_eq(int(s.nodes["app"]["servers"]), 1)` at the tick-59 assertions and `2` after the tick-65 `sim.step()` (the join moved from 60 to 65 with the health check).
- Add test `test_app_count_shows_live_servers` in `tests/game/test_hud.gd`: an app node (so `setup` gave it the CountRow) given `show_metrics({"servers": 3, "healthy": true})` shows "3" in `CountRow/Count`.
- `factory test tests/sim/test_simulator.gd` and `factory test tests/game/test_hud.gd` must pass, then the full gate

## Constraints
- Expected size: ~30 changed lines across 5 files. If it's much bigger, stop and report.
- `sim/` stays pure: no Node classes. Use static types.
- Don't touch: `addons/`, `game/run/`
