## Problem
Every browser refresh resets the game: the canvas goes back to a lone client and the player rebuilds everything by hand. Nothing is written to storage today. On the web, files in `user://` live in the browser's IndexedDB and survive a refresh, so the design can be autosaved there and restored on load.
## Acceptance criteria
- **AC1**: After a player edits the design and the game is loaded again, the same components, positions, server counts and wires are on the canvas, and Launch is enabled if the design has a client to db path
- **AC2**: A missing, corrupt, wrong-version or empty save opens the normal starting canvas with one client and raises no script error
- **AC3**: Automated tests never read or write a player's save unless the test sets a path itself
## Out of scope
- Resuming a run in progress: a refresh during a run returns to build mode with the design intact
- Stars, achievements and codex (059), named templates (045)
- Multiple save slots, save/load buttons, export to file
- Changing what Retry does
## Assumptions
- The owner approved adding this to the MVP scope on 2026-12-17.
- One autosave per level, named after the level file.
- Saving is silent. A failed write only logs a warning.
- An edit made less than half a second before a refresh may be lost.
