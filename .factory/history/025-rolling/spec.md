## Problem
Deploys are the main live decision. Rolling is the baseline, trading capacity for zero extra cost.

## Acceptance criteria
- **AC1**: A rolling deploy with batch N lowers capacity by exactly one batch at a time and adds no cost
- **AC2**: A big-bang deploy switches every instance in one tick
- **AC3**: A finished deploy applies the release's effect, such as 30% less CPU per request

## Constraints and references
- docs/02-core-loop.md:123-140
- docs/03-simulation-model.md:262-290
