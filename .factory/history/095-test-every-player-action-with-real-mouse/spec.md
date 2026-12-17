## Problem
Connecting components was broken for players while every test passed (item 082). The tests emitted `connection_request` by hand, with the same wrong argument count the handler expected. Most other actions are still tested by emitting signals, so the same kind of bug could be hiding there.

## Acceptance criteria
- **AC1**: A shared test helper performs clicks, drags and key presses with real input events, and the existing wire drag test uses it
- **AC2**: Build actions are tested with real input: add from the palette, change an app's count, unplug a wire, delete a component
- **AC3**: Run actions are tested with real input: Launch, the speed buttons, "+ server" and Retry
- **AC4**: `CLAUDE.md` requires a real-input test for every new player action

## Out of scope
- Rewriting the older tests that emit signals; no new test may do that
- Fixing unrelated bugs these tests find: report each one in the task report
- Browser tests (separate item)
