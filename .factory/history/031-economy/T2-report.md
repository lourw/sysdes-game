Status: done
Gate: PASS (lint, test)
## Changed
- `sim/business_models.gd` (new): `BusinessModel extends RefCounted` — `_client`/`_endpoints` set by `configure(client, level)`; base `earn()` returns 0.0; `static create(model, client, level)` maps `"ads"`/`"e_commerce"`/`"marketplace"` to subclasses, anything else (incl. `""`, `"subscription"`) to the base, and calls `configure`. Inner `TaggedModel` (configure → super + `_setup()`; `earn()` sums successful requests × `_rate_per_action` over endpoints whose `action` equals `_tag`); `AdsModel` (`ad_view` × `revenue_per_view`), `EcommerceModel` (`order` × `order_value`), `MarketplaceModel` (`transaction` × `transaction_value * fee_pct`). Missing client params default to 0.0. All static-typed, no rand.
- `sim/business_models.gd.uid` (new): Godot-generated uid, committed with the script.
- `tests/sim/test_business_models.gd` (new) + `.uid`: four hand-computed tests driving `BusinessModel.create(...).earn(...)` directly.

## Tests
- `test_ads_earns_only_tagged_endpoints`: 500 views × $0.004 = $2.00; untagged POST /photo's 100 requests earn nothing.
- `test_ecommerce_earns_per_completed_order`: 3 orders × $25 = $75.
- `test_marketplace_earns_fee_per_transaction`: 10 transactions × ($40 × 2%) = $8.00.
- `test_unknown_model_and_missing_params_earn_nothing`: `""`/`"subscription"`/`"api_platform"` earn 0.0 despite tagged successes; missing `order_value` → 0.0, no crash.
- Focused `factory test` and full `factory gate --item 31 --task 2` (lint + whole suite) pass.

## Follow-ups
- T3: `"subscription"` interval payouts (currently falls through to the zero-earning base).
- T4: simulator wiring — per-endpoint success counting and calling `earn()` in the §8 settle; simulator.gd untouched here as instructed.
- Latency→conversion penalty stays out of scope; `earn()` takes no p95 yet (per packet).
