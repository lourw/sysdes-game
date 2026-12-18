## Problem
Launch floats alone at the top right of the screen, away from the other build controls, where it is easy to miss. The owner wants it in the canvas toolbar.

## Acceptance criteria
- **AC1**: in build mode, Launch is the last item in the canvas toolbar, after a separator, and it stands out from the icon buttons
- **AC2**: Launch still works as before: disabled until a client has a path to a db, starts the run when clicked, hidden during a run, and back after Retry
- **AC3**: while Launch is disabled, hovering it explains why: "Connect a client to a db to launch"

## Out of scope
- The run view's speed buttons
- New validation rules for launching
