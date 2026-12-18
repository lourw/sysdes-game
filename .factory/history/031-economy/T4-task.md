## Goal
Make `Simulator.step()` earn through the `BusinessModel` from T2 instead of `revenue_per_request`: build a per-endpoint map of successful requests each tick and pass it to `earn()`, so tagged endpoints earn continuously and errors earn nothing. Then switch the slice level onto T3's subscription payouts by deleting its `revenue_per_request` line. The two slice pass tests that blocked the previous run go green because subscription pays the same total: 120 subs x $5 x 100/600 = $100 at ticks 99, 199, ..., 599 = $600, equal to the old 0.002 x 500 req/s x 600 ticks (burn is 3x$50 + $20 + $300 = $470/month; cash stays positive, minimum ~$22 just before the first payout).

## Read first (only these; use the line ranges)
- `sim/simulator.gd` (`_init`): where the model is created.
- `sim/simulator.gd` (`step`): `emitted`, the existing local `eps`, then `snap.error_rate` and T1's `_econ.settle(...)` near the end.
- `sim/business_models.gd` (from T2+T3): `create(model, client, level)` and `earn(tick, actions_by_endpoint)`.
- `sim/tracers.gd` (`_pick_endpoint`): shares are not normalized; sum them and divide, as it does.
- `sim/slice_result.gd:28-30`: final cash < 0 fails the run.
- `data/levels/sourdough_slice.json` (from T3): client now has subscription numbers; still has `revenue_per_request`.
- `tests/sim/test_simulator.gd` (`test_cash_after_one_tick` and `test_errors_earn_nothing`): convert to the new mechanism.
- `tests/sim/test_slice_level.gd:24-38`: `_design` and `_snaps` helpers.

## Do
- Housekeeping first: the worktree may hold uncommitted WIP in `sim/simulator.gd` and `tests/sim/test_simulator.gd` from the earlier blocked run of this task. If it matches this packet, keep and finish it; otherwise rewrite it here.
- In `sim/simulator.gd`, add a member `var _model: BusinessModel` and set it in `_init`: `BusinessModel.create(str(level.get("business_model", "")), level.get("client", {}), level)`.
- Add a helper `_successful_actions(emitted: float, error_rate: float) -> Dictionary`:
  - Read the level's `endpoints`, sum their `share`; if the sum is `<= 0.0`, return `{}`.
  - For each endpoint with a share above 0, ADD `emitted * share / share_sum * maxf(0.0, 1.0 - error_rate)` under its name, so two endpoints with one name don't overwrite each other.
- In `step()`, after `snap.error_rate` is set, use `var revenue: float = _model.earn(snap.tick, _successful_actions(emitted, snap.error_rate))`. Don't declare another `eps` in `step()`: it already has one.
- Keep T1's settle call, the Operation surcharge and the patch penalty as they are.
- Stop reading `revenue_per_request` in the simulator. The field stays in `sim/level.gd` and the validator.
- Delete the line `"revenue_per_request": 0.002,` from `data/levels/sourdough_slice.json`. That single line is the only data change allowed.
- Convert the two tests, keeping their expected cash:
  - `test_cash_after_one_tick`: replace `revenue_per_request` with `"business_model": "ads"`, `"client": {"revenue_per_view": 0.01}` and one endpoint `{"name": "GET /feed", "share": 1.0, "action": "ad_view", "work": [{"op": "read", "entity": "posts", "count": 1}]}`. Cash stays `1000.0 + 1.0 - 370.0 / 600.0`.
  - `test_errors_earn_nothing`: same ads fields. The error rate is 1.0, so cash stays `100.0 - 50.0 / 600.0`.

## Verify
- Add `test_revenue_only_from_tagged_endpoints` in `tests/sim/test_simulator.gd`: flat 100 req/s, read share 0.9, starting cash 1000, 600 ticks/month, ads at 0.01 per view; endpoints `GET /feed` (share 0.8, `ad_view`) and `GET /static` (share 0.2, no action), each with one read. Design client -> lb -> app S -> db M. After one step the error rate is 0 and cash is `1000.0 + 0.8 - 370.0 / 600.0`.
- Add `test_subscription_pays_on_billing_tick` in `tests/sim/test_slice_level.gd` (AC2 end to end): with `_design(3)` and `_snaps`, let `cash_delta(t) = snaps[t].cash - snaps[t-1].cash`; assert `cash_delta(99) - cash_delta(98)` is 100.0 within 0.0001 (the running costs cancel out).
- `factory test tests/sim/test_simulator.gd` must pass, then the full gate, including the replay tests and `test_three_apps_pass` / `test_one_app_scaled_in_time_passes`, which must go green unchanged on the subscription payouts.

## Constraints
- Expected size: ~60 changed lines in `sim/simulator.gd` + `tests/sim/test_simulator.gd`, ~8 new lines in `tests/sim/test_slice_level.gd`, 1 deleted line in the slice JSON. Stop and report if it's much bigger.
- No randomness in the revenue path. Call `earn()` exactly once per step: subscription (T3) keeps state between calls.
- `test_simulator_has_no_type_checks` bans some text in `simulator.gd`, including `_cost(`, `_base(` and `"app"`.
- DECIDED: per-endpoint success uses the global `snap.error_rate`, split by share and clamped at 0. The sim has no per-endpoint errors yet.
- Don't touch: `sim/business_models.gd`, `sim/economy.gd`, `sim/level.gd`, `sim/level_validator.gd`, `game/`; in `data/` only the one `revenue_per_request` deletion.

## Out of scope
- The SubscriptionModel itself and the slice client numbers (T3, merged before this task).
- Latency conversion and debt (item 032)
- Removing `revenue_per_request` from `sim/level.gd` or the validator
