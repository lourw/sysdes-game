## Problem
Adding a cache mid-run is useless until the App is wired to it. Rewiring goes through a rollout strategy like any other change.

## Acceptance criteria
- **AC1**: A config deploy applies edge and cache-pattern changes as instances roll over, not at once
- **AC2**: A rewire that would make an invalid graph is refused when queued, with a reason

## Constraints and references
- docs/02-core-loop.md:134-140
