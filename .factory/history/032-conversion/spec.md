## Problem
Latency should cost money now, and debt should have consequences without ending the run.

## Acceptance criteria
- **AC1**: Conversion is 1 up to the p95 threshold, then falls linearly to its floor
- **AC2**: The first tick below zero cash emits one debt event and marks the run as having been in debt

## Constraints and references
- docs/02-core-loop.md:77-92
- docs/03-simulation-model.md:294-316
