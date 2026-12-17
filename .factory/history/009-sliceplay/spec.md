## Problem
The editor and the run view exist separately. Playtest 1 needs one flow: build, launch, add a server while live, and see the result.

## Acceptance criteria
- **AC1**: The slice level loads from `data/levels/sourdough_slice.json`, and a design with one App server fails its p99 target while three Apps pass
- **AC2**: Launch switches from build to run with the player's design, and the end of a run shows pass or fail with a Retry button
- **AC3**: Clicking Add server during a run queues `add_app`, and the node shows the boot countdown

## Constraints and references
- Out: brief, stars, story
