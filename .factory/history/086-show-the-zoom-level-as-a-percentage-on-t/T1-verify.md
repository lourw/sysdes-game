Verdict: PASS

## AC check
- AC1: ✅ `test_zoom_reset_shows_the_percentage` asserts the "Zoom Reset" button's text is "100%" with a null icon at start, and "150%" after `graph.zoom = 1.5`. Both would fail if `_process` stopped updating text or clearing the icon (build_view.gd:84-92).
- AC2: ✅ Same test clicks the button via `PlayerInput.click_control` (real viewport mouse input, not a signal emission) and asserts `graph.zoom == 1.0` and text back to "100%".

## Evidence
- `factory test tests/game/test_build_view.gd`: PASS (run fresh from the worktree at cfe3352).
- `factory gate --item 86 --task 1`: PASS lint, PASS test.
- Diff touches only `game/build/build_view.gd` and `tests/game/test_build_view.gd` (~48 lines, in line with the ~45 estimate). `sim/`, `addons/`, `game/run/` untouched.
- Packet "Do" items all present: tooltip-based lookup stored in `_zoom_reset: Button`, `_process` polling with write-only-on-change, icon re-clear guard, `custom_minimum_size.x = 56`, null guard in `_process`. No leftover debug code.

## Findings
- [nit] `game/build/build_view.gd:80`: the 56px width pin has no test asserting `custom_minimum_size.x`. Cosmetic; no AC covers it, so not blocking.

No blocking findings: tests are non-tautological (they read the live button/graph state, not the implementation's internals) and fail if the behavior breaks.
