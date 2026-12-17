Verdict: PASS

## AC check
- AC4: ✅ CLAUDE.md:37 adds "**Every new player action has a real-input test** that performs it through `tests/helpers/player_input.gd` and checks the result. Emitting the signal by hand doesn't count." — placed immediately after the sim-test rule, exactly as the packet specified. Covered by `test_claude_md_covers_rules` (needle `player_input.gd`); focused test passes, full gate (lint + test) passes.

## Evidence
- `tests/test_docs.gd:6` needle added per packet Verify step.
- Non-tautological: `rg -n "player" CLAUDE.md` matches only line 37, so deleting the rule fails the test.
- Referenced helper `tests/helpers/player_input.gd` exists (created in an earlier task), so the rule points at a real file.
- Scope: 1 added line + 1 modified line across 2 files — within the ~5-line budget, no scope creep, no debug code.
- `factory test tests/test_docs.gd`: PASS. `factory gate --item 95 --task 4`: PASS (lint, test).

## Findings
- [nit] `tests/test_docs.gd:6`: substring needle only proves the string exists; a gutted rule that keeps `player_input.gd` (e.g. "should consider a test") would still pass. The packet prescribed exactly this needle, so no change requested.
