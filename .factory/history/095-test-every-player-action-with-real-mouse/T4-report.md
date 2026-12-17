Status: done
Gate: PASS (lint, test)
## Changed
- `CLAUDE.md`: added a rule after the sim-test rule — every new player action has a real-input test performed through `tests/helpers/player_input.gd`; emitting the signal by hand doesn't count.
- `tests/test_docs.gd`: added `player_input.gd` to the needles in `test_claude_md_covers_rules`.
## Tests
- `test_claude_md_covers_rules` in `tests/test_docs.gd`: proves CLAUDE.md documents the real-input rule. Written first and seen to fail (12/13 asserts) before the rule was added; passes after.
## Follow-ups
- None.
