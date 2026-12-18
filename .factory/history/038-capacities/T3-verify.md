Verdict: PASS

## AC check
- AC2: ✅ `test_provisioning_order` (tests/test_calibration.gd:124) strictly asserts cache 30 < app 60 < replica 180 from the JSON; `test_cache_faster_than_db` (tests/test_calibration.gd:108) strictly asserts cache.latency 0.5 < db_primary.latency 4.0 and cache.S.capacity 60000 > db_primary.S.capacity 3000. Both read the data file (not tautological): breaking any ordering or deleting a key fails the test. Existence asserts first, static types, one message per assert.
- `factory test tests/test_calibration.gd`: PASS. `factory gate --item 38 --task 3`: PASS (lint + test).
- Constraints met: valid JSON (parses in tests), 4-space indent, no tabs; diff 27+30 lines vs ~24+~20 expected; no sim/docs touched; retrieved = 2026-12-18; all required fields (value/unit/aws/source/note/unverified) present on all 3 entries; no debug leftovers.

## Findings
- [nit] `data/calibration.json:258`: `provisioning.replica` = 180 with note "app boot 60 + replica_sync_operation.gd SYNC_TICKS 120" contradicts the sim: adding a replica is a single 120-tick sync that *replaces* boot — "syncs from the primary instead of plain-booting" (sim/simulator.gd:128-131; sim/operations/replica_sync_operation.gd:28; docs/02:118 "Add a read replica | 120s+"; docs/03:306 "syncing phase for 120 s ... Only then does it accept reads"). Scenario: a later task wires calibration into the sim and finds the table's 180 is 50% above the game's actual 120. This is the packet's own arithmetic (it dictated 180), not builder invention; AC2's ordering invariant holds at 120 too, so non-blocking. Owner should reconcile value+note during the web pass.

## The 3 entries (all `unverified: true` — need owner web-pass re-verification)
| key | value | real-world scale (per note) | source (recorded, not opened) |
|---|---|---|---|
| provisioning.cache | 30 sim ticks | ElastiCache node creation: minutes | docs.aws.amazon.com/AmazonElastiCache/latest/redemg/Create.html |
| provisioning.app | 60 sim ticks | EC2 launch: ~1 minute | aws.amazon.com/ec2/faqs/ |
| provisioning.replica | 180 sim ticks | RDS replica: minutes–tens of minutes, longest (data copy) | docs.aws.amazon.com/AmazonRDS/latest/UserGuide/USER_ReadRepl.html |

Cache 30 matches cache_sim.gd:36-37; app 60 matches component_sim.gd:56-57 (app_sim.gd does not override). Replica entry flagged above.
