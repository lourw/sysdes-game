## Goal
Give client traffic its own module: create `sim/traffic.gd` (`class_name Traffic`) that samples the level's keyframe curve per tick, and use it in `sim/simulator.gd` instead of the inline `TrafficCurve.sample(...)` call. AC1: the rate interpolates linearly between keyframes and holds after the last one.

## Read first (only these; use the line ranges)
- `sim/curve.gd:1-19`: existing `TrafficCurve.sample(curve, tick)` — keep it; `Traffic` delegates to it.
- `sim/simulator.gd:1-34` (members + `_init`) and `sim/simulator.gd:73-90` (`step()`; line 85 is the inline sample to replace).
- `tests/sim/test_flow.gd:1-13`: GUT test style to copy (`extends GutTest`, static types, hand-computed numbers in comments).
- `docs/03-simulation-model.md:83-94`: "Traffic curves" spec.

## Do
- Create `sim/traffic.gd`:
  - `class_name Traffic`, `extends RefCounted`, doc comment pointing at docs/03 §2 "Traffic curves".
  - Members: `_curve: Array`, `_noise: float`, `_rng := RandomNumberGenerator.new()`.
  - `func _init(level: Dictionary, rng_seed: int) -> void`: `_curve = level.get("curve", [])`, `_noise = float(level.get("noise", 0.0))`, `_rng.seed = rng_seed`. `_noise` and `_rng` stay unused in this task — task T2 uses them next; that is intended.
  - `func rate_at(tick: int) -> float:` returns `TrafficCurve.sample(_curve, tick)`. No noise yet.
- In `sim/simulator.gd`: add member `var _traffic: Traffic`; in `_init` set `_traffic = Traffic.new(level, rng_seed)`; replace line 85's `TrafficCurve.sample(_level.get("curve", []), snap.tick)` with `_traffic.rate_at(snap.tick)`. Leave the simulator's own `_rng` member alone.
- Godot writes `sim/traffic.gd.uid` on import — commit it with the script.

## Verify
- New `tests/sim/test_traffic.gd` (`extends GutTest`) using the doc example curve `[[0, 1000.0], [120, 1000.0], [125, 8000.0], [200, 8000.0], [260, 1500.0]]`, noise unset (defaults 0), seed 12345. Assert with `assert_almost_eq(..., 0.001)`:
  - `rate_at(0) == 1000.0` (at first keyframe)
  - `rate_at(60) == 1000.0` (flat between equal keyframes)
  - `rate_at(122) == 3800.0` (linear: 1000 + 7000 * 2/5)
  - `rate_at(230) == 4750.0` (linear: 8000 + (1500-8000) * 30/60)
  - `rate_at(300) == 1500.0` (holds after last keyframe)
  - empty curve: `Traffic.new({}, 1).rate_at(5) == 0.0`
- `factory test tests/sim/test_traffic.gd` must pass, then `factory test tests/sim/test_simulator.gd` (existing levels have no noise → simulator numbers must be byte-identical), then the full gate.

## Constraints
- Expected size: ~55 changed lines across 4 files (traffic.gd ~18, simulator.gd 3, test ~30, uid). Much bigger → stop and report.
- `sim/` purity: RefCounted only, no Node/SceneTree/`res://game`; static types everywhere (`var f: float`).
- Do not modify `sim/curve.gd` or the doc — behavior matches docs/03 §2 already.

## Out of scope
- Noise (T2), endpoint fan-out (T3), key buckets/skew, Flow objects, per-client curves, forecast modes.
