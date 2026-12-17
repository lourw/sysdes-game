Verdict: PASS

## AC check
- AC2: ✅ `test_snapshot_has_all_metrics` asserts per-node entries with all NodeModel keys + `healthy`, every edge's rate, p99, error_rate and `cash` on the Snapshot returned by `step()`, plus `to_dict` passthrough. Packet's two Verify tests present and meaningful: `test_cash_after_one_tick` hand-computes 1000 + 100·0.01 − (20+50+300)/600 (independently re-derived, correct); `test_errors_earn_nothing` pins error_rate 1.0 and cash 100 − 50/600, so it fails if revenue used `emitted` instead of `emitted − errors`. Removing the burn fails test 1. Neither is tautological.
- Cash may go negative: no clamp at sim/simulator.gd:69-71. ✅
- Cost table matches docs/03-simulation-model.md §9 exactly (LB 20, App 50/100/200, DB 150/300/600); `_monthly` multiplies by `count` (sim/simulator.gd:27-28) per packet. Old `cash` level key fully replaced; no stale consumers (grep clean).
- `factory gate --item 6 --task 2`: PASS (lint, test). sim/ purity and determinism untouched.

## Findings
- [nit] `sim/simulator.gd:28`: the `* count` burn multiplier is untested — every cash test uses count=1, so deleting it keeps the suite green. Scenario: a 2×App S design would burn 50/mo instead of 100. Fix: one test with `{"count": 2}` and a hand-computed burn.
- [nit] `sim/simulator.gd:68`: `ticks_per_month` defaults to `INF`, so a level that forgets the key silently pays zero burn forever. Fix: default to 1.0 (or push a warning) so misconfigured levels show up.
- [nit] `sim/simulator.gd:69`: revenue is recognized at emit, so requests sitting in a backlog earn before being served, and DB-side `dropped` arrives in DB units (app→db edges carry rate×amp), so a DB failure shaves revenue by units, not requests (e.g. read_share 0.9, count=0 DB: 120 units dropped counted as 120 lost requests, ~17% overcount). Run-total conservation still holds for request-unit failures and this mirrors T1's error_rate semantics, so acceptable for the slice — worth a comment so it isn't forgotten when the full economy (§8) lands.
