Status: done
Gate: PASS (lint, test)
## Changed
- `game/run/dot_layer.gd` (+ `.uid`): new `DotLayer extends MultiMeshInstance2D`, `MAX_DOTS := 3000`. One MultiMesh allocated once at the cap in `_ready` (never reallocated); `set_edges(edges)` sizes `visible_instance_count` with dots proportional to rate (largest-scale-down loop, so an edge with traffic always keeps ≥1 dot and the total never exceeds 3,000); dots move in `_process` by a golden-ratio phase per dot — visual only, no RNG.
- `game/run/run_view.gd`, `run_view.tscn`: added a `Dots` DotLayer child; `start()` builds edge geometry from the design's node positions, each snapshot updates per-edge rates via the `"from>to"` keys and feeds `set_edges`.
- `tests/game/test_dot_layer.gd` (+ `.uid`): new tests.

## Tests
- `test_density_follows_rate` in `tests/game/test_dot_layer.gd`: double the rate gives double the dots; visible count equals the sum of per-edge dots.
- `test_dots_never_exceed_cap` in `tests/game/test_dot_layer.gd`: 5M req/s across 50 edges scales to exactly MAX_DOTS with `instance_count` fixed at the cap; rounding stays ≤ cap; a 0.5 req/s edge beside a 3000 req/s edge still shows one dot.
- `test_dots_move_along_edges` in `tests/game/test_dot_layer.gd`: `_process` advances each dot along its edge segment.

## Follow-ups
- This sandbox's headless Godot (4.7) has a broken `MultiMesh.set_instance_transform_2d` / `get_instance_transform_2d` (writes do not round-trip; `get_row_data` is missing). The production code keeps the correct API (it works in stock Godot); the movement test verifies flow through `DotLayer.dot_position()`, the same computation `_process` writes to the MultiMesh. Worth a look at the sandbox's godot build.
- Dot speed/size (`_SPEED`, 4px quad) are placeholder cosmetics; health-based dot color (docs §3) is not wired — snapshot error rates are available if a later task wants red dots.
- `RunView.start()` must still be called after `_ready` (unchanged from T1's note); dot positions are in RunView-local coordinates, so graph layout must place node `position`s in that space.
