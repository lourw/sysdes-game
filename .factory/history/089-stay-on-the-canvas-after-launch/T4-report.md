Status: done
Gate: PASS (lint, test)
## Changed
- `sim/simulator.gd`: `step`'s forward loop now sets `res["servers"] = sim.model.servers` next to `res["healthy"]`, so every snapshot carries the live pool size (post-`_advance_operations()`, so nothing lands in the snapshot the tick it starts). Flows into `to_dict` automatically; no `snapshot.gd` change.
- `game/build/component_node.gd`: `show_metrics` writes `metrics["servers"]` straight to the `CountRow/Count` label when the node has one and the key is present. Does not call `set_count` (it clamps to 20 and would clobber the build-mode count).
- `docs/03-simulation-model.md`: added `servers` to the per-tick per-node record list (line 212).
- `tests/sim/test_simulator.gd`, `tests/game/test_hud.gd`: assertions below.
## Tests
- `test_new_app_serves_after_65_ticks` (extended): `servers` is 1 at tick 59 (queued server not yet in the pool) and 2 after the tick-65 `sim.step()` (join with the health check). Failed before the change with "Invalid access to property or key 'servers'".
- `test_app_count_shows_live_servers` in `tests/game/test_hud.gd`: an app node given `show_metrics({"servers": 3, "healthy": true})` shows "3" in `CountRow/Count`. Failed before the change.
## Follow-ups
- The run overlay (`game/run/`, untouched per packet) still needs to pass `servers` through to `show_metrics` each frame; this task only makes the number available and displayable.
- Packet didn't dictate behavior for non-app nodes (no CountRow) — guarded by `_count_label != null`, nothing to show.
