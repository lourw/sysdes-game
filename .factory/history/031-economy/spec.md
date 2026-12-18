## Problem
Each client earns money its own way. Cash has to follow successful user actions, not raw requests.

## Acceptance criteria
- **AC1**: Ads, e-commerce and marketplace earn continuously from their tagged endpoints, and errors earn nothing
- **AC2**: Subscription pays only at billing intervals
- **AC3**: Costs cover every node including booting ones, plus CDN GB and queue messages

## Constraints and references
- docs/02-core-loop.md:48-76
- docs/03-simulation-model.md:294-316
