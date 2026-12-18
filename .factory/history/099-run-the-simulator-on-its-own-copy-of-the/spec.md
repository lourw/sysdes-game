## Problem
`Simulator` keeps the caller's `Design` object and edits it. A queued `remove` deletes the node from the player's own canvas design, and a config deploy rewires it. The design that started a run is then gone, so a run can't be replayed, retried or compared from design + seed + action log. Measured: after a run removes `b`, the caller's design holds only `c, a, db`.
## Acceptance criteria
- **AC1**: A regression test reproduces the bug and passes after the fix: after a run with a `remove` and a config deploy, the design passed to `Simulator.new` is unchanged
- **AC2**: The same design object, level, seed and log run twice give identical snapshots, including the first tick after a `remove`
## Out of scope
- Showing live graph changes on the canvas (items 052 and 054)
