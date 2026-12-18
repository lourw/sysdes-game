## Problem
The key lesson is that a slow DB exhausts app servers whose CPUs are idle. That needs Little's Law, not scripted cascades.

## Acceptance criteria
- **AC1**: A slow DB raises App latency and lowers App effective capacity while App CPU utilization stays low
- **AC2**: Putting a Queue between App and DB removes the effect for writes
- **AC3**: Requests slower than the client timeout (default 2 s) count as `timeout` errors and still use capacity

## Constraints and references
- docs/03-simulation-model.md:120-158
- docs/03-simulation-model.md:178-210
- Uses the previous tick's response time
