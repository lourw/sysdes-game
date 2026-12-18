Verdict: PASS

## AC check
- AC1: ✅ All 6 mapping-table rows (db_primary.S/M/L, db_primary.storage, db_standby, read_replica) present in `entries` with value/unit/aws/source/retrieved; keys, units and `aws` basis match the packet table exactly, in table order. `factory test tests/test_calibration.gd` passes; `factory gate --item 37 --task 4` passes (lint + test).

## Findings (FAIL only if at least one is blocking)
- [nit] `data/calibration.json:69-122`: all 6 new entries carry `unverified: true` — no price was read off a page. Packet's fallback ("add unverified + report") was followed correctly, and I independently confirmed this environment blocks web access (webfetch → Permission denied), so "never write from memory" could not be satisfied the normal way. Values match AWS's documented model (Multi-AZ = 2× Single-AZ → 2.0; replica billed at Single-AZ rate → 1.0) and docs/07:19-20 expectations. Owner must open the pricing page and clear the 6 flags.
- [nit] `tests/test_calibration.gd:54-77`: the schema loop only iterates entries that exist — deleting any of the 6 keys would still pass every test. AC1's key coverage is by inspection only. Packet forbade touching tests, so raise as a follow-up (assert the required key list), not against this commit.

Scope/other checks: commit touches only `data/calibration.json` (+54 lines vs ~45 expected — fine); valid 4-space-indent JSON (test parses it); `retrieved` = 2026-12-17 = today; no sim/game/docs/tests changes; no leftover debug artifacts.

Table for the owner (key | value | unit | source):
- db_primary.S | 0.072 | USD/hour | https://aws.amazon.com/rds/postgresql/pricing/
- db_primary.M | 0.152 | USD/hour | https://aws.amazon.com/rds/postgresql/pricing/
- db_primary.L | 0.868 | USD/hour | https://aws.amazon.com/rds/postgresql/pricing/
- db_primary.storage | 0.115 | USD/GB-month | https://aws.amazon.com/rds/postgresql/pricing/
- db_standby | 2.0 | multiplier of db_primary price | https://aws.amazon.com/rds/postgresql/pricing/
- read_replica | 1.0 | multiplier of db_primary price | https://aws.amazon.com/rds/postgresql/pricing/
All six: `unverified: true` — confirm on the page, then clear flags.
