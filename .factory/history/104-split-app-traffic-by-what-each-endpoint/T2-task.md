## Goal
`AppSim.outbound_shares` sends each class where it belongs.
## Read first (only these)
- `sim/components/app_sim.gd`: whole file; the cache-aside and replica rules to keep
- `sim/components/cache_sim.gd` (`miss_fraction`): and `pattern`, `crashed`
- `sim/simulator.gd` (`step`): how returned shares become edge rates
- `docs/03-simulation-model.md` section 3, "Routing rules"
- `tests/sim/test_replica.gd`: style
## Do
- Store `RequestMix.per_request(level)` in `_init`. Write one split that returns downstream id to units per request, and an entry (0.0 if unused) for every downstream:
  - Reads, 1 unit each. With a cache-aside cache: the cache gets all reads (0 if crashed), and the misses go on to the stores. With a read-through cache: the cache gets all reads and the stores none.
  - Reads for the stores go evenly to healthy replicas, else to the DB, else to the crashed replicas so the errors stay visible.
  - Writes, 3 units each, go to the DB.
  - Jobs go evenly to queues, else evenly to workers.
- If any downstream is not a cache, replica, db, queue or worker, return `{}` (today's even split).
- Replace `_replica_split` and `_amp` where the new split covers them. Keep `edge_multiplier` for the `{}` path.
## Verify
- In `tests/sim/test_endpoints.gd`, add `test_app_sends_each_class_to_its_component`: client, App L, DB L, queue, worker; app wired to db and queue, queue to worker, worker to db; 100 req/s with the spec's two endpoints. First tick: `app>db` 300, `app>q` 10, `q>w` 10.
- Cache, replica, slice and cash tests must stay green with the same numbers: their levels have no endpoints, or ones that match `read_share`.
## Constraints
- Expected size: ~75 changed lines plus tests. Don't touch `sim/simulator.gd` or `sim/router.gd`.
