## Goal
Catch a slow tick at the size the docs promise.
## Read first (only these)
- `tests/sim/test_perf.gd`: style and the existing 3-node check
## Do
- Add `test_30_node_tick_budget`: client to lb; lb to 22 App L; each app to one DB L and 5 replicas L (30 nodes, 155 edges); curve 1,000 to 4,000 req/s over 900 ticks, read share 0.9.
- Time three runs of 300 ticks, take the fastest, print it, and assert it is under 3,000 microseconds per tick. Say in a comment that it measured 4,100 before the neighbor cache and that item 035 tightens it.
- If the result is over 3,000, stop and report the number. Don't raise the limit.
## Verify
- `factory test tests/sim/test_perf.gd`, then the full gate.
## Constraints
- Expected size: ~35 lines in one test file.
