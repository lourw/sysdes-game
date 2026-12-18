Status: done
Gate: PASS (lint, test)
## Changed
- `game/run/dot_layer.gd`: replaced `_from`/`_to` with `_paths: Array[PackedVector2Array]` (one resampled path per edge) and `_dot_edge: PackedInt32Array` (edge index per dot). `set_edges` now accepts an optional `path: PackedVector2Array` per edge, falling back to `[from, to]`. Added `set_path(index, points)` which swaps an edge's path every frame without rebuilding dots, backed by `_resample()` which resamples any polyline to 33 points evenly spaced by length (32 steps), ignoring bad indices/empty points and collapsing zero-length paths to copies of the first point. `dot_position` now looks up `t * 32` and lerps between the two neighbouring resampled points. Single MultiMeshInstance2D unchanged.
- `tests/game/test_dot_layer.gd`: added `test_dots_follow_a_bent_path_at_even_speed`.
## Tests
- `test_dots_follow_a_bent_path_at_even_speed` in `tests/game/test_dot_layer.gd`: proves dots follow a bent path (0,0)→(100,0)→(100,300), total length 400, at even speed: dot at (0,0) at `_time` 0, at (100,0) at `0.25 / _SPEED` (exactly the corner), at (100,100) at `0.5 / _SPEED` (along the second leg, not the chord); `assert_almost_eq` ±(0.1, 0.1). Written first and observed failing (dots on the chord) before implementing.
- Existing `test_density_follows_rate`, `test_dots_never_exceed_cap`, `test_dots_move_along_edges` still pass (straight-path fallback unchanged).
## Follow-ups
- Callers (e.g. `run_view.gd`, untouched per packet) don't pass `path` yet; wiring curved wire geometry to `set_edges`/`set_path` is a later task.
- Diff is 82 insertions / 11 deletions vs the ~65-line estimate — the extra is `_resample()` plus doc comments; no scope added.
