## Problem
Latency ignores the two components that exist to cut it. Measured:
- A CDN absorbs 95% of requests, but all 200 tracers still walk on to the App and DB, and the client's response time includes both in full. Read-through cache hits have the same fault. A CDN or cache therefore can't improve p99.
- A Queue acknowledges in 2 ms, and the mean response time says so, but tracers walk on through the worker: p50 12.8 s and p99 75.9 s for the same run.
## Acceptance criteria
- **AC1**: A regression test reproduces the bug and passes after the fix: a node's response time weights downstream time by the share of its requests that go downstream
- **AC2**: A tracer ends at a CDN or read-through cache with that tick's hit probability
- **AC3**: A tracer ends at a Queue
## Out of scope
- Timeouts per tracer
