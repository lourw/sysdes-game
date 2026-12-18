## Problem
Level designers decide which releases are bad, and patches come with deadlines. Neither may be random.

## Acceptance criteria
- **AC1**: A scripted bad release errors X% of requests on the new version only, so a 5% canary hurts 5% of traffic
- **AC2**: Rolling back ends the errors
- **AC3**: A missed patch deadline triggers the level's incident event, and a patch finished in time does not

## Constraints and references
- docs/02-core-loop.md:123-140
