## Goal
Add the fourth business model to `sim/business_models.gd`: subscription. It earns nothing between billing intervals, then pays active subscribers x monthly fee x the interval's share, all at once. Successful sign-ups grow the subscriber count, so errors cost future payouts (docs/02 model table). This task is unit-level only: the simulator starts earning through models in T4. Also give the slice level its subscription numbers WITHOUT removing the old revenue field, so nothing changes on the still-current revenue path.

## Read first (only these; use the line ranges)
- `sim/business_models.gd` (from T2): `BusinessModel.create`, `configure` and `TaggedModel`, the shapes to copy.
- `tests/sim/test_business_models.gd` (from T2): test style. `test_unknown_model_and_missing_params_earn_nothing` includes `"subscription"` and stays green after this task: its client has no `billing_interval`, so the model earns 0.0. Update that test's "(until T3)" comment to say subscription with no interval earns nothing.
- `docs/02-core-loop.md:62-75`: the business model table and the interval payout rule.
- `data/levels/sourdough_slice.json:1-21`: the subscription level; today its client has only a name.
- `sim/level_validator.gd:33`: `client` is only checked to be a Dictionary; new keys pass.

## Do
- Housekeeping first: the worktree may hold uncommitted leftovers from the earlier blocked T4 run (`sim/simulator.gd`, `tests/sim/test_simulator.gd`). Discard them (`git checkout -- sim/simulator.gd tests/sim/test_simulator.gd`) and keep those two files out of your commit; T4 rebuilds them.
- In `sim/business_models.gd`, add inner class `SubscriptionModel extends BusinessModel` and return it from `create()` for `"subscription"`.
- `configure()`: call `super`, then read from `client`: `subscribers` (float, default 0.0), `monthly_fee` (float, default 0.0), `billing_interval` (int ticks, default 0). Read `ticks_per_month` from `level` (default INF).
- `earn(tick, actions)`:
  - Every tick, add the successful requests of endpoints whose `action` is `"subscribe"` to the running subscriber count (one new subscriber per successful request).
  - If `billing_interval <= 0` or `(tick + 1) % billing_interval != 0`, return 0.0.
  - Otherwise return `subscribers * monthly_fee * billing_interval / ticks_per_month` (float math). This tick's sign-ups count.
- `data/levels/sourdough_slice.json`: set `client` to `{"name": "Sourdough Subscription", "subscribers": 120, "monthly_fee": 5.0, "billing_interval": 100}`. KEEP `"revenue_per_request": 0.002` and leave the endpoints untagged. Until T4 wires the models, `Simulator.step()` still earns through `revenue_per_request`; deleting it now bankrupts `test_three_apps_pass` and `test_one_app_scaled_in_time_passes` (SliceResult fails cash < 0). T4 deletes it.
- `docs/02-core-loop.md`, under the business model table: one bullet saying each successful `subscribe` action adds a subscriber, and that a payout covers one interval's share of the monthly fee.

## Verify
- In `tests/sim/test_business_models.gd`, with 600 ticks/month and client `{subscribers: 100, monthly_fee: 6.0, billing_interval: 10}`:
  1. `test_subscription_pays_only_at_intervals`: ticks 0-8 earn 0.0, tick 9 earns `100 * 6 * 10 / 600 = 10.0`, ticks 10-18 earn 0.0, tick 19 earns 10.0.
  2. `test_signups_grow_the_payout`: endpoint `{"name": "POST /sub", "share": 1.0, "action": "subscribe"}` with 5.0 successes on each of ticks 0-9 -> 150 subscribers, so tick 9 earns 15.0.
  3. `test_failed_signups_add_nothing`: same endpoint with 0.0 successes each tick -> tick 9 earns 10.0.
  4. `test_subscription_without_interval_never_pays`: no `billing_interval` -> 0.0 on ticks 0-20, no crash.
- `factory test tests/sim/test_business_models.gd` must pass, then the full gate. The slice pass tests must stay green on `revenue_per_request` untouched. The end-to-end billing test inside a run belongs to T4, not here.

## Constraints
- Expected size: ~40 changed lines plus tests, across 5 files. Stop and report if it's much bigger.
- No randomness. All state lives in the model instance, so replays stay identical. `earn()` mutates state, so it must be called at most once per tick; T4 guarantees that.
- Don't touch: `sim/simulator.gd`, `sim/economy.gd`, `sim/level.gd`, `sim/level_validator.gd`, `game/`. In the slice JSON touch only the `client` dict; keep `revenue_per_request`.

## Out of scope
- Simulator wiring, deleting `revenue_per_request` from the slice JSON, and the slice billing-tick test (T4).
- Payout countdown in the HUD (item 049) and final level balance (items 056 and 071)
- Cancellations: docs/02 rules out churn
- Latency conversion and debt (item 032)
