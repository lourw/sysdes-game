Verdict: PASS

## AC check
- AC2: ✅ One MultiMeshInstance2D (DotLayer itself; single `Dots` node in run_view.tscn, no per-dot nodes created anywhere). Density: `test_density_follows_rate` — 100 vs 200 req/s must give exactly 2x dots, fails if allocation stops tracking rate. Cap: `test_dots_never_exceed_cap` — 5M req/s scales to exactly 3000, `instance_count` allocated once at MAX_DOTS in `_ready`, rounding path stays ≤ cap with min 1 dot on a slow edge. Bonus `test_dots_move_along_edges` checks flow + on-segment positions. All four mutation-sensitive; no tautologies. Scale-down loop provably terminates (shrink ≥0.998x/iter, rounding floors at 0/1 per edge). Snapshot keys `from>to` match sim/simulator.gd:106.

## Findings (FAIL only if at least one is blocking)
- [nit] `game/run/run_view.gd:66-69`: `_update_dots` calls `set_edges` on every snapshot tick unconditionally, re-running the full allocation loop and rebuilding `_from/_to/_phase` each tick even when no rate changed. Scenario: 4x run rewrites up to 3000 array slots per tick with identical values. Fix: skip `set_edges` when all rates match the previous tick.
- [nit] `game/run/dot_layer.gd:26-27`: if `set_edges` is ever called before `_ready` (multimesh null), `_ready` then resets `visible_instance_count = 0` and the dots silently never draw. Current flow (RunView.start after tree entry) never hits this. Fix: re-apply the stored visible count in `_ready`.

Gate: lint PASS, full test PASS.
