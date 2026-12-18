## Goal
Dots travel only on a straight from/to line today. Let each edge have a polyline path that can be replaced every frame without rebuilding the dots.

## Read first (only these; use the line ranges)
- `game/run/dot_layer.gd:8-77`: fields and `set_edges`
- `game/run/dot_layer.gd:109-122`: `_process` and `dot_position`
- `tests/game/test_dot_layer.gd:1-62`: helpers and test style

## Do
- Replace `_from` and `_to` with `_paths: Array[PackedVector2Array]` (one per edge) and `_dot_edge: PackedInt32Array` (edge index per dot).
- `set_edges` accepts an optional `path: PackedVector2Array` per edge. Without it, use `[from, to]` as now.
- Add `func set_path(index: int, points: PackedVector2Array) -> void`. It resamples the points to 33 evenly spaced ones (32 steps by length along the path), so placing a dot is a constant-time lookup and speed is even. Ignore a bad index or empty points, and handle a zero-length path.
- `dot_position` finds its step from `t * 32` and lerps between the two neighbouring points.

## Verify
- Add test `test_dots_follow_a_bent_path_at_even_speed` in `tests/game/test_dot_layer.gd`: one edge with rate 1.0 and path (0,0), (100,0), (100,300), total length 400. With `_time` at 0 the dot is at (0,0); at `0.25 / DotLayer._SPEED` it is at (100,0); at `0.5 / DotLayer._SPEED` it is at (100,100). Use `assert_almost_eq` with (0.1, 0.1).
- `factory test tests/game/test_dot_layer.gd` must pass, then the full gate

## Constraints
- Expected size: ~65 changed lines across 2 files. If it's much bigger, stop and report.
- Keep the single MultiMeshInstance2D. Never one node per dot. Use static types.
- Don't touch: `sim/`, `addons/`, `game/run/run_view.gd`
