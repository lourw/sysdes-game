## Problem
Each component comes online differently, and that order is part of what players learn.

## Acceptance criteria
- **AC1**: A new cache joins after 30 s with warmth 0
- **AC2**: A new replica adds load to the primary while syncing, and accepts reads only when done

## Constraints and references
- docs/02-core-loop.md:112-121
- docs/03-simulation-model.md:262-290
