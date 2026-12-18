## Problem
The run's error rate decides pass or fail and revenue, but it is wrong both ways. Measured:
- An App at 133% load with a p99 of 86 s has all 400 requests counted as timeouts on the client node, yet `snap.error_rate` is 0, so they all earn money. `docs/03` section 4 says timeouts are errors.
- With the DB down and only writes, the error rate is 3.0 (300%), because drops are counted in DB units and a write is 3 units.
## Acceptance criteria
- **AC1**: A regression test reproduces the bug and passes after the fix: requests that time out count in `snap.error_rate`
- **AC2**: `snap.error_rate` and every node's `error_rate` stay between 0 and 1
## Out of scope
- Splitting errors by endpoint
