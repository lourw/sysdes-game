Verdict: PASS

## AC check
- AC3: ✅ `test_dots_follow_a_bent_path_at_even_speed` (tests/game/test_dot_layer.gd:63) proves dots follow a bent path at even speed: quarter length lands exactly on the corner (100,0), half length on the second leg (100,100) not the chord. The test discriminates: old from→to lerp gives (25,75) at t=0.25 and parameter-based resampling gives (50,0) — both fail the 0.1 tolerance. "Stay on after pan/zoom/move": `dot_position` reads `_paths[_dot_edge[i]]` live every frame (dot_layer.gd:166-172) and `set_path` swaps an edge's path with no dot/multimesh rebuild (dot_layer.gd:96-100), so caller-updated paths take effect on the next `_process`.

## Evidence
- `factory test tests/game/test_dot_layer.gd` → PASS
- `factory gate --item 89 --task 1` → PASS (lint, test)
- Scope: diff touches only `game/run/dot_layer.gd` (+61/-11) and the test file; `sim/`, `addons/`, `run_view.gd` untouched. Single MultiMeshInstance2D kept (instance_count still allocated once in `_ready`). Static types used throughout.
- Edge cases checked: empty points (guarded in `set_path`, fallback `[from,to]` in `set_edges`), zero-length and single-point paths (total ≤ 0 → fill first point), bad index ignored, `mini(int(step), _STEPS-1)` keeps `path[i+1]` in range even at t→1.

## Findings
- [nit] `game/run/dot_layer.gd:96`: `set_path` itself has no direct test (dot switching to a replaced path without re-calling `set_edges`, and the zero-length-path fill). The packet's Verify only required the one test, so non-blocking; a follow-up wiring task should add a set_path round-trip test.
- [nit] `game/run/dot_layer.gd:130`: `_resample` allocates a fresh 33-point PackedVector2Array on every `set_path` call; with the per-frame use the docblock advertises this is steady per-frame allocation. Fine for MVP edge counts, worth reusing buffers if edge counts grow.
