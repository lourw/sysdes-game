Verdict: PASS

## AC check
- AC2 (overall half): ✅ `test_percentile_hand_math` hand-computes nearest-rank p50/p95/p99 (100/190/198 for 1..200) plus the empty-array zeros; `test_p99_matches_mm1_theory` steps 300 ticks of a single M/M/1 (db M, 400 req/s) and asserts mean `snap.p99` within 10% of the hand-derived theory 0.011 + ln(100)/2400 = 0.0129188. I re-derived: db mu=1200 (`sim/components/db_sim.gd:16`), rho=1/3, Sakasegawa exponent sqrt(2·(1+1))−1=1 gives wait=1/2400 (`sim/node_model.gd:57`), client mu=INF → wait 0, tracer walk adds base+edge+Exp(mean wait) (`sim/tracers.gd:115-127`) — the theory matches the code path. Per-endpoint half is T3 (out of scope). Wiring: `tests/sim/test_simulator.gd` asserts ordering, `0.04 < p99 < 0.25`, and `d["p50"]`/`d["p95"]` round-trip through `to_dict()`.

## Verification performed
- Hand-checked percentile indices including float rounding (0.95·200 and 0.99·200 round to exact integers in doubles).
- Confirmed `_p99` fully deleted, no leftover callers (`rg _p99` finds only test names), and nothing overwrites `snap.p99` after the tracer block in `step()`.
- `factory test tests/sim/test_tracers.gd` PASS; `factory gate --item 21 --task 2` PASS (lint + full test); `test_slice_level.gd` and `test_hud.gd` pass directly.
- Scope: 5 files touched, all allowed; `slice_result.gd`, `game/`, `node_model.gd`, tracer walk untouched. 76+/22− vs ~60 expected — includes mandated comments/tests, not much bigger.

## Findings
- [nit] `tests/sim/test_tracers.gd:176`: the M/M/1 theory p99 (0.011 + ln(100)/2400 ≈ 0.012919) is numerically almost identical to the deleted approximation's output (0.011 + 4.6/2400 ≈ 0.012917), so this test alone could not distinguish the new percentile code from the old formula; the hand-math test and the simulator wiring tests are what actually pin the new behavior. No change requested — inherent to AC2's phrasing.
