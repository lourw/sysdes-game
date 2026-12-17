## Goal
Make this a project rule, so new features don't repeat the mistake.

## Read first (only these)
- `CLAUDE.md`: the Rules list
- `tests/test_docs.gd`: the test that checks CLAUDE.md

## Do
- Add a rule after the one about sim tests: every new player action has a test that performs it with real input through `tests/helpers/player_input.gd`. Emitting the signal by hand doesn't count.

## Verify
- Add `player_input.gd` to the needles in `test_claude_md_covers_rules`.
- `factory test tests/test_docs.gd` must pass, then the full gate

## Constraints
- Expected size: ~5 changed lines across 2 files.
