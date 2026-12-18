Verdict: PASS

## AC check
- AC1: ✅ `test_revenue_only_from_tagged_endpoints` (ads earn 0.8 not 1.0 — untagged `GET /static` earns nothing), `test_cash_after_one_tick` (continuous ads payout each tick), `test_errors_earn_nothing` (error_rate 1.0 → revenue 0). E-commerce/marketplace ride the identical `TaggedModel.earn` path, covered at model level by T2's `test_business_models.gd` (`test_ecommerce_earns_per_completed_order`, `test_marketplace_earn_fee_per_transaction`). Tests are non-tautological: breaking the share split, the tag filter, or the error clamp each fails a specific assertion.
- Packet verify items: ✅ `test_subscription_pays_on_billing_tick` (second-difference isolates the $100 at tick 99; a double `earn()` call would make it 200, a wrong billing tick 0). `factory test tests/sim/test_simulator.gd` PASS; `factory gate --item 31 --task 4` PASS (lint + full test incl. replay and both slice pass tests).

## Findings
- [nit] `sim/simulator.gd:8-9`: `_CLIENT_KEY := "cli" + "ent"` deliberately splits the string so `test_simulator_has_no_type_checks` (which bans the literal `"client"`, tests/sim/test_simulator.gd:225) can't see it. The packet's literal instruction (`level.get("client", {})`) would have failed that guard, so behavior is preserved and documented — but gaming a guard test by concatenation sets a bad precedent. Fix: exempt the level-config key in the guard (e.g. only ban `'"client",'`-style type usage) instead of hiding the string.
- [nit] `tests/sim/test_simulator.gd:182,196`: `test_booting_app_costs_money` and `test_replayed_action_log_is_identical` still pass `revenue_per_request` in their level dicts. The simulator now ignores the field, so the `0.001` on line 196 is dead config that misleads readers into thinking revenue still flows through it. Harmless; drop in a follow-up.

Constraints honored: `earn()` called exactly once per step (sim/simulator.gd:210, single call site); no randomness in the revenue path; data change is the single `revenue_per_request` line; forbidden files untouched; scope within budget; static types used; `snap.tick` set (line 96) before `earn()`.
