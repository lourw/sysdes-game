## Problem
A crash is recorded three ways: a capacity scale from `Events`, a `crashed` flag on some components, and setting `servers` to 0. They disagree. Measured:
- A crashed read replica never gets its flag, so the App keeps sending it reads: 45% errors for as long as it is down, with a healthy replica beside it.
- A crashed DB reports `healthy: true` and 0% utilization, so the canvas shows it green as "OK 0%".
- A rolling deploy on a crashed read-through cache drives its pool to -1 servers, and it ends at 0 after everything recovers.
## Acceptance criteria
- **AC1**: A regression test reproduces the bug and passes after the fix: a crash never changes a pool's server count, and a pool that started with 1 server has 1 server after a crash and a rolling deploy overlap
- **AC2**: Every component type gets the same crash flag from crash events, and the App sends no reads to a crashed replica
- **AC3**: A snapshot reports `healthy: false` for a node exactly while it is crashed
## Out of scope
- New visuals for health (item 050)
- Zone outages
