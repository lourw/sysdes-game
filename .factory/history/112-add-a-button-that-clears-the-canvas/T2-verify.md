Verdict: PASS

## AC check
- AC1: ✅ `test_clicking_clear_and_confirming_empties_the_canvas` — real click on `_clear_button` via `PlayerInput.click_control`, dialog visibility asserted, real click on `get_ok_button()`; asserts design keeps exactly `client_1`, zero edges, canvas connection list empty, canvas children are exactly `["client_1"]`, and Launch disabled. Would fail if confirmed weren't wired to `clear_canvas()` or if the fresh client weren't re-added.
- AC2: ✅ `test_cancelling_clear_keeps_the_design` — deep-copies `to_dict()` before, clicks `get_cancel_button()`, asserts dialog closed, full design dict (nodes, wires, positions, counts) unchanged, wire still drawn, Launch still enabled. Would fail if `confirmed` fired on cancel.
- AC3: ✅ `test_clear_is_hidden_outside_build_mode` — visible in build, hidden after clicking Launch, hidden on result screen, visible again after clicking Retry, all through real input. Matches `set_locked(next != "build")` in main.gd:129, which keeps the button hidden through result and restores it on Retry.

## Test runs
- `factory test tests/game/test_run_input.gd`: 9/9 pass (log confirms all 3 new tests ran).
- `factory test tests/game/test_main_flow.gd`: pass.
- `factory gate --item 112 --task 2`: PASS (lint, test).

## Findings
- [nit] `tests/helpers/player_input.gd:35-43`: the helper grew an embedded-window walk-up not listed in the packet's Do ("~80 lines across 4 files"; actual 103 across 5). Justified — the packet's Verify mandates clicking `get_ok_button()` through `PlayerInput.click_control`, impossible without it — and it is a no-op for normal controls (loop only engages when the control's viewport is a non-root Window), so no regression risk; full gate confirms.

## Notes
- Toolbar order verified: children `_ready` before parent, so Clear (BuildView._ready) lands before Main's separator + Launch (main.gd:38-39).
- `clear_canvas()`'s `if _locked: return` guard plus hidden button during lock is correct double-defense; `grab_focus()` after confirm and cancel matches packet.
- No leftover debug code; static types used throughout the diff.
