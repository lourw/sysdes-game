Status: done
Gate: PASS (lint, test)
## Changed
- Discarded leftover uncommitted changes to `sim/simulator.gd` and `tests/sim/test_simulator.gd` from the blocked T4 run (per packet); they are not in this change.
- `sim/business_models.gd`: added inner class `SubscriptionModel extends BusinessModel` and a `"subscription"` arm in `create()`. `configure()` reads `subscribers`, `monthly_fee` (floats, default 0.0) and `billing_interval` (int, default 0) from client, plus `ticks_per_month` from level (default INF). `earn(tick, actions)` adds successful `"subscribe"`-tagged requests to the running subscriber count every tick, then returns 0.0 unless `billing_interval > 0` and `(tick + 1) % billing_interval == 0`, in which case it returns `subscribers * monthly_fee * billing_interval / ticks_per_month` (this tick's sign-ups count). Also dropped the stale "until T3" note from the base `earn()` docstring.
- `tests/sim/test_business_models.gd`: four hand-computed subscription tests (packet numbers: 600 ticks/month, 100 subs x $6 x interval 10); `_model()` helper gained an optional `level` dict; updated the "(until T3)" comment to say subscription with no billing_interval earns nothing (that test stays green).
- `data/levels/sourdough_slice.json`: client is now `{"name": "Sourdough Subscription", "subscribers": 120, "monthly_fee": 5.0, "billing_interval": 100}`; `revenue_per_request: 0.002` kept, endpoints left untagged, so the current revenue path is unchanged until T4.
- `docs/02-core-loop.md`: bullet under the business-model table: each successful `subscribe` adds a subscriber; a payout covers one interval's share of the monthly fee.
## Tests
- `test_subscription_pays_only_at_intervals` in `tests/sim/test_business_models.gd`: ticks 0-8 and 10-18 earn 0.0, ticks 9 and 19 earn 100*6*10/600 = 10.0.
- `test_signups_grow_the_payout`: 5 successes/tick on `POST /sub` over ticks 0-9 -> 150 subs, tick 9 earns 15.0.
- `test_failed_signups_add_nothing`: 0.0 successes each tick -> tick 9 still earns 10.0.
- `test_subscription_without_interval_never_pays`: no `billing_interval` -> 0.0 on ticks 0-20, no crash.
- Saw all three payout tests fail before implementing; `factory test tests/sim/test_business_models.gd` then PASS, `factory gate --item 31 --task 3` PASS (lint, test) with the slice pass tests still green on `revenue_per_request`.
## Follow-ups
- T4 wires the models into the simulator, deletes `revenue_per_request` from the slice JSON, and owns the end-to-end billing-tick test.
- `earn()` mutates subscriber state, so it must be called at most once per tick; T4 must guarantee that.
