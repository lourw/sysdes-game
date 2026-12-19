## Problem
`RunView._process` can step the sim several times in one frame, but it only emits the last snapshot. The result screen scores what it received, so a slow frame or a high speed drops ticks from the score: the same run can pass or fail depending on the player's frame rate. Fast-forward (item 048), graphs (051) and the debrief (065) would all inherit the gaps.
## Acceptance criteria
- **AC1**: A regression test reproduces the bug and passes after the fix: `snapshot_ready` fires once for every simulated tick, in order, whatever the frame time or speed
- **AC2**: Canvas, dots and HUD still refresh at most once per frame, from the latest tick
## Out of scope
- New speeds (item 048)
