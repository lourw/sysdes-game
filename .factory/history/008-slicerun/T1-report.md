Status: done
Gate: PASS (lint, test)
## Changed
- `game/run/run_view.gd`: deleted the undeclared `_running = true` (blocking parse error — the whole script failed to compile, so the scene loaded broken). Added `_done` guard: once the run reaches `length`, `_process` returns early and can never step the sim past the end; `start()` resets it.
- `tests/game/test_run_view.gd` (+ `.uid`): new RunView smoke test, the coverage the finding said was missing.
## Tests
- `test_start_emits_snapshots_and_stops_at_length` in `tests/game/test_run_view.gd`: loads `run_view.tscn` (proves it compiles/instantiates), calls `start()`, pumps `_process`; proves exactly `length` snapshots (ticks 0..length-1), processing stops at length, and further `_process` calls step nothing. This is not theoretical: before the `_done` guard, pumping `_process` after the end kept stepping ticks 3, 4, 5 — the test fails on the old code.
- `test_speed_buttons_set_clock_speed` in `tests/game/test_run_view.gd`: emitting the 1×/4× buttons' `pressed` sets `_clock.speed` to 1.0/4.0.
- Existing `tests/game/test_sim_clock.gd` (frame-rate independence, 4x, cap) still passes; `factory gate --item 8 --task 1` PASS.
## Follow-ups
- None blocking. Note for the wiring task: `start()` must be called after `_ready` (buttons are connected there), which matches how BuildView is driven.
