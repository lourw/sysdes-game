## Problem
Playtest 1 asks whether watching traffic is fun. The player needs moving traffic, stressed nodes, and cash and latency on screen.

## Acceptance criteria
- **AC1**: The clock steps the sim at 5 ticks per real second at 1× and 20 at 4×, whatever the frame rate
- **AC2**: All dots are drawn by one `MultiMeshInstance2D`, with density proportional to edge rate and at most 3,000 dots
- **AC3**: Node color follows utilization, and the HUD shows current cash and p99

## Constraints and references
- Out: pause, other speeds, particles, alerts
- docs/04-tech-stack.md:157-162 for the dot rules
