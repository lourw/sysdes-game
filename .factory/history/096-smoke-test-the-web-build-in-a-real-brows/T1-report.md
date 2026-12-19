Status: done
Gate: PASS (lint, test)
## Changed
- `game/smoke.gd` (new + `.uid`): `Smoke extends Node` with `static enabled()` for `--smoke` / web `smoke=1` (copied from PerfProbe), `report()` returning `state` plus `targets` (`add_<type>`, `launch`, `retry`, `<id>.in`/`<id>.out` in viewport coords, only visible and non-disabled), and `_process` printing `smoke: <json>` on change. It never presses, wires or launches.
- `game/main.gd`: `_ready` adds a `Smoke` child only when `Smoke.enabled()`, then sets `level["length"] = Smoke.LEVEL_TICKS` (60). Without the flag nothing changes.
- `tests/game/test_smoke_mode.gd` (new + `.uid`): the two packet tests.
## Tests
- `test_reported_positions_work_with_a_real_mouse` in `tests/game/test_smoke_mode.gd`: drives the whole game using only `report()` positions and real mouse events through the viewport — clicks `add_app`/`add_db`, drags `client_1.out`→`app_1.in` and `app_1.out`→`db_1.in`, clicks `launch` — and asserts the state becomes "run"; also asserts a disabled launch is not reported.
- `test_smoke_mode_is_off_by_default` in `tests/game/test_smoke_mode.gd`: `Smoke.enabled()` is false headless and a normal Main has no Smoke child.
## Follow-ups
- GUT's own output panel (`/root/GutRunner/GutLayer/GutScene`) is shown by the runner even headless and covers the right half of the screen, swallowing all pushed clicks there (x > ~640) — this is why no earlier test could click Launch with real input. The new test hides that CanvasLayer while driving the mouse; any future test clicking the right half needs the same, so consider a shared helper or a runner option (vendored `addons/gut` would need patching for the latter).
- Smoke mode is not in `docs/` yet (perf mode is in docs/04); an owner may want a doc line added alongside this feature.
- The 60-tick shortening runs in `Main._ready` behind `Smoke.enabled()`, which tests cannot force headless, so that line is covered by inspection only (`Smoke.LEVEL_TICKS`).
- Total change is ~140 lines (66 + 6 + 68) vs the packet's ~80 estimate; the overage is the packet-mandated test plus comments.
