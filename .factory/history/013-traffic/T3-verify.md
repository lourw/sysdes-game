Verdict: PASS

## AC check
- AC3: ✅ `test_expand_reads_fan_out` asserts `expand([{op:"read",count:3}], 1000.0) == {"read": 3000.0}` with a hand-computed constant; fails if the count multiplication or op→class mapping breaks. Docs-example test (`expand_all` at total 1000 → read 2100 / write 50 / job 50 / static 250, sum 2450) matches docs/03 §"Endpoints (what levels define)" line-for-line and its arithmetic is exact in IEEE754. Default-count and unknown-op cases covered per packet.

## Findings (FAIL only if at least one is blocking)
- [nit] `sim/endpoints.gd:19`: packet says the result contains "only non-zero classes", but a zero-rate contribution inserts a zero entry: `expand([{"op":"read"}], 0.0)` → `{"read": 0.0}` (similarly `expand_all` with `share: 0.0`). Degenerate input only, no consumer is wired yet (out of scope), and the natural reading ("only classes present in work appear") is satisfied. Fix if desired: skip when `rate * n == 0.0` or drop zero entries before returning.

## Evidence
- `factory test tests/sim/test_endpoints.gd` → PASS (4s).
- `factory gate --item 13 --task 3` → lint PASS, test PASS.
- Diff is exactly the 4 expected files (script + uid, test + uid); `sim/simulator.gd`, `sim/flow.gd`, docs untouched; no other `sim/` file references `Endpoints` (wiring correctly out of scope). Pure RefCounted, static types throughout, no rng, no debug leftovers. 85 added lines vs ~65 expected — slightly over, not "much bigger".
