Status: done
Gate: PASS (lint, test)
## Changed
- `data/calibration.json`: +3 entries at end of `entries`, unit `sim ticks` (1 tick = 1 simulated second), values equal to the game's current compressed times so the file records reality:

| key | value | real-world scale | source |
|---|---|---|---|
| `provisioning.cache` | 30 | ElastiCache node creation: minutes | https://docs.aws.amazon.com/AmazonElastiCache/latest/redemg/Create.html |
| `provisioning.app` | 60 | EC2 launch: ~1 minute | https://aws.amazon.com/ec2/faqs/ |
| `provisioning.replica` | 180 | RDS replica creation + data copy: minutes to tens of minutes, longest of the three | https://docs.aws.amazon.com/AmazonRDS/latest/UserGuide/USER_ReadRepl.html |

  Each entry carries `retrieved: 2026-12-18`, a `note` giving the real-world scale, that the value is the compressed game time per docs/07:47's fun-wins rule, and "UNVERIFIED: web access unavailable in the authoring environment, URL not opened", plus `"unverified": true` (T1 precedent). Values match `cache_sim.gd:36` (30), `component_sim.gd:56` (60), and 60 + `SYNC_TICKS` 120 (`replica_sync_operation.gd:10`) = 180. No sim value changed.
- `tests/test_calibration.gd`: +2 tests, static types, has-key guard per assert (test_every_mvp_row_priced idiom). TDD: `test_provisioning_order` was written first and failed on the missing keys before the data entries landed.

## Tests
- `test_cache_faster_than_db` in `tests/test_calibration.gd`: proves AC2's real-world ordering — `cache.latency` (0.5 ms) < `db_primary.latency` (4.0 ms) strict, and `cache.S.capacity` (60,000) > `db_primary.S.capacity` (3,000) strict.
- `test_provisioning_order` in `tests/test_calibration.gd`: proves AC2's provisioning ordering — 30 < 60 < 180 strict, read as floats.
- Focused run passes; full gate PASS (lint + all tests).

## Follow-ups
- Owner web pass (not a factory task, no web access in sandbox): open the 3 URLs above and lift `"unverified": true` on `provisioning.{cache,app,replica}` — same pass as T1's capacity entries and T2's App req/s pin; docs/07 "To do" line 58 stays open until then.
- Wiring `provisioning.*` into the sim (`boot_ticks()`/`SYNC_TICKS` reading calibration) is explicitly out of scope per packet; the recorded values match current code so the wiring is a behavior-preserving change later.
