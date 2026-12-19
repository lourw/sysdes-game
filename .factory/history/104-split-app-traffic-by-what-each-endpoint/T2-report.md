Status: done
Gate: PASS (lint, test)
## Changed
- `sim/components/app_sim.gd`: `_init` stores `RequestMix.per_request(level)`; `outbound_shares` is now one class split (reads 1 unit → cache-aside cache then misses to healthy replicas → DBs → crashed replicas; writes 3 units → DBs; jobs → queues else workers; an explicit 0.0 entry for every wired downstream). Returns `{}` (today's even split via `edge_multiplier`) when a downstream is not a cache/replica/db/queue/worker, including a read-through cache. `_replica_split` and `_share` removed; `_amp`/`edge_multiplier` kept for the `{}` path.
- `tests/sim/test_endpoints.gd`: added `test_app_sends_each_class_to_its_component`.
- `tests/sim/test_backpressure.gd`: `test_queue_stops_the_coupling`'s queue-chain level now declares one enqueue endpoint (share 1.0) so the queue receives the same 600 msg/s through jobs; the control run uses a no-endpoint `read_share` 0.9 level, keeping its 720 DB units/s. All asserted numbers unchanged.
- `tests/sim/test_economy.gd`: `test_booting_server_and_queue_charged` level declares one enqueue endpoint (app→queue→worker is a job chain); msgs-based assertions unchanged.
- `sim/components/replica_sim.gd`: comment fix (`_replica_split` → `outbound_shares`).
## Tests
- `test_app_sends_each_class_to_its_component` in `tests/sim/test_endpoints.gd`: 100 req/s of the spec's two endpoints (0.9×3 reads, 0.1×(1 write+1 enqueue)) gives app>db 300, app>q 10, q>w 10 on the first tick; failed 50/50/50 before the fix (AC1).
- Full suite green: cache, replica, slice and cash numbers are byte-identical (their levels have no endpoints or an endpoint mix equal to `read_share`, AC2); `factory gate --item 104 --task 2` PASS.
## Follow-ups
- Read-through cache returns `{}`: the packet's "cache gets all reads and the stores none" collides with AC2 — `test_read_through_forwards_misses` pins app>cache at the full request flow (240) for a no-endpoint level whose App has no DB edge, so class-splitting there would drop writes. The read-through cache already forwards its own misses (docs/03 line 112). Making it class-split needs an owner decision and new test numbers (216/189).
- All-replicas-down with no DB: store reads now go only to the crashed replicas (errors visible, per packet); writes with no DB drop as unroutable. The old code spread the full amp over the dead replicas. No test pins either; worth a look if a level hits it.
- A second cache-aside cache on the same App now gets 0.0 (idle) instead of an even share of the store units. No test.
- AC3 (worker writes cost 3 DB units) is T3; untouched.
