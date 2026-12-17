## Goal
Playback speed is independent of frame rate.
## Read first
- `docs/03-simulation-model.md:13-27`
- `sim/simulator.gd`
## Do
- `game/run/sim_clock.gd`: `class_name SimClock extends RefCounted`, `TICKS_PER_SECOND := 5.0`, `speed: float`, `advance(delta: float) -> int` returning the whole ticks due and keeping the remainder. Cap at 20 ticks per call.
- `game/run/run_view.gd` and `.tscn` (`class_name RunView extends Control`): `start(design, level, rng_seed)`, steps in `_process`, emits `snapshot_ready(snapshot)`, has 1× and 4× buttons, and stops at the level's `length`.
## Verify
Add `tests/game/test_sim_clock.gd`: `test_rate_is_frame_rate_independent` (60 x 1/60 s and 10 x 0.1 s both give 5 ticks), `test_4x_gives_20_ticks`.
## Constraints
- ~80 lines. No drawing here.
