## Problem
A run needs a fair verdict from fixed rules that the debrief and the balancing script share.

## Acceptance criteria
- **AC1**: A run passes when p99 holds in every 10 s window, total error rate is within target, and final cash is at least 0
- **AC2**: Stars follow the rules: 2 for the cash target, 3 only if never in debt and either the bonus event was survived or no window was breached

## Constraints and references
- docs/03-simulation-model.md:339-352
- docs/02-core-loop.md:93-98
- Replaces the slice's result check
