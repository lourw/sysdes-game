## Goal
Let a browser test find things on the canvas: print where they are, and nothing more.

## Read first (only these)
- `game/run/perf_probe.gd` (`enabled`): the URL and argument check to copy
- `game/main.gd`: the state flow, `_launch` and the Retry button
- `game/build/build_view.gd`: the palette and graph nodes
- `tests/helpers/player_input.gd`, `tests/game/test_main_flow.gd`: test helpers and style

## Do
- Add `game/smoke.gd`, `class_name Smoke extends Node`, with `static func enabled() -> bool` for `smoke=1` or `--smoke`, and a `main: Main` field. `Main._ready` adds it only when enabled, and then sets the level's length to 60 ticks.
- `func report() -> Dictionary` returns `state` and `targets`, a map from name to `[x, y]` in viewport coordinates: `add_<type>` for palette buttons, `launch`, `retry`, and `<id>.in` / `<id>.out` for component ports. Include only what is visible and enabled.
- In `_process`, print `smoke: ` plus the report as JSON whenever it changed.
- It must never press, wire or launch anything.

## Verify
- Add `tests/game/test_smoke_mode.gd`, test `test_reported_positions_work_with_a_real_mouse`: using only positions from `report()` and the input helper, add an app and a db, drag client to app and app to db, click `launch`, and assert the state is "run". Await 3 frames between steps.
- Test `test_smoke_mode_is_off_by_default`: a normal Main has no Smoke child.
- `factory test tests/game/test_smoke_mode.gd` must pass, then the full gate

## Constraints
- Expected size: ~80 changed lines across 3 files plus `.uid` files. If it's much bigger, stop and report.
- Use static types. Don't touch: `sim/`, `addons/`
