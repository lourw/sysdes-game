Status: done
Gate: PASS (lint, test)
## Changed
- `tests/sim/test_perf.gd`: added `test_30_node_tick_budget` — builds the docs' promised 30-node / 155-edge design (client → lb → 22 App L; each app → one DB L and 5 replicas L), runs the 1,000→4,000 req/s curve over 900 ticks at read share 0.9, times three runs of 300 ticks, takes and prints the fastest, asserts under 3,000 us/tick. Comment records 4,100 us before the neighbor cache and that item 035 tightens the budget.
## Tests
- `test_30_node_tick_budget` in `tests/sim/test_perf.gd`: proves a tick of the 30-node design stays under the 3 ms budget; measured 2,869.2 us/tick fastest run (also asserts the graph is exactly 30 nodes / 155 edges so a silently-rejected edge can't weaken the guard).
## Follow-ups
- Headroom is ~4% on this machine (2,869 vs 3,000 us); item 035 was already planned to tighten the budget, and CI machines with less headroom may see flakiness before then.
