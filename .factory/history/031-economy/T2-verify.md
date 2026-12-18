Verdict: PASS

## AC check
- AC1: ✅ `test_ads_earns_only_tagged_endpoints` (500 views × $0.004 = $2.00 while the untagged endpoint's 100 requests contribute 0 — summing it would give 2.4, so the test fails if tagging breaks), `test_ecommerce_earns_per_completed_order` (3 × $25 = $75.0), `test_marketplace_earns_fee_per_transaction` (10 × $40 × 2% = $8.0). Errors earn nothing: `earn()` reads only successful-request counts (`actions_by_endpoint.get(name, 0.0)`, sim/business_models.gd:56-57), and `test_unknown_model_and_missing_params_earn_nothing` covers fallback models and missing client params → 0.0, no crash. All asserts are hand-computed constants with 1e-9 tolerance; none tautological.

## Evidence
- `factory test tests/sim/test_business_models.gd` → PASS; GUT log: 1 script, 4 tests, 7 asserts, all passing (vacuous-pass ruled out: missing file → FAIL).
- `factory gate --item 31 --task 2` → lint PASS, test PASS (whole suite green).
- Diff scope: 4 new files only (sim class 82 lines, tests 67, 2 uids); simulator.gd, economy.gd, data/, game/, docs untouched. Model strings `"ads"/"e_commerce"/"marketplace"` and tags `"ad_view"/"order"/"transaction"` match spec exactly (sim/business_models.gd:27-33, 66, 72, 79). Static types throughout, RefCounted, no rand, no leftover debug output.

## Findings
- [nit] `tests/sim/test_business_models.gd:13-50`: no case calls `earn()` with a tagged endpoint absent from `actions_by_endpoint` (e.g. `earn(0, {}) == 0.0`). The zero-default path is proven only indirectly; add one line to make "errors earn nothing" directly asserted.

Non-blocking: total 149 code lines vs the packet's ~80 estimate, but every line maps to a spec'd class/method (doc comments account for much of it); no scope creep.
