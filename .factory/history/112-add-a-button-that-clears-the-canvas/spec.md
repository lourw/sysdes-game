## Problem
Once Retry keeps the player's design (item 111), starting over means deleting every component by hand. Players need one button that wipes the canvas and returns it to the starting state.

## Acceptance criteria
- **AC1**: clicking "Clear" in the canvas toolbar and confirming leaves only a fresh, unwired client_1 on the canvas and in the Design, and Launch is disabled
- **AC2**: cancelling the confirmation leaves the design unchanged
- **AC3**: the Clear button is hidden during a run and on the result screen, and visible in build mode

## Out of scope
- Undoing a clear: item 042 covers undo for all build-mode edits
- A clear button on the result panel
- Resetting the zoom or scroll position

## Assumptions
- Requested by the owner on 2026-12-18.
- A cleared canvas matches a first launch: one client, not zero nodes.
- Clearing asks for confirmation, because autosave overwrites the saved design within 0.5 s and undo doesn't exist yet.
