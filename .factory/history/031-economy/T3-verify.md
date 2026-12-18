Verdict: PASS

## AC check
- AC2 (Subscription pays only at billing intervals): ✅ `test_subscription_pays_only_at_intervals` drives ticks 0-19 and pins ticks 0-8/10-18 to 0.0 and ticks 9/19 to the hand-computed 10.0 (100 × 6 × 10 / 600). A model paying every tick, or paying on `tick % interval`, fails at tick 0 and tick 9. `test_subscription_without_interval_never_pays` covers the `billing_interval <= 0` guard (no crash, 0.0 over ticks 0-20). Sign-up growth (`test_signups_grow_the_payout`: 15.0 at tick 9 counting this tick's sign-ups) and failed sign-ups (`test_failed_signups_add_nothing`: 10.0) match the packet's hand-computed numbers exactly. Tests call `BusinessModel.create("subscription", ...)`, so reverting the `create()` wiring drops tick-9 pay to 0.0 and fails them — not tautological.

## Verification run
- `factory test tests/sim/test_business_models.gd`: PASS
- `factory gate --item 31 --task 3`: PASS (lint, test)

## Packet compliance
- Commit 71338a7 touches exactly 4 files (104+/8-), within the ~40-lines-plus-tests budget. `sim/simulator.gd` and `tests/sim/test_simulator.gd` are absent from the commit; `git status` is clean (blocked-T4 leftovers discarded). Untouchables (`simulator.gd`, `economy.gd`, `level.gd`, `level_validator.gd`, `game/`) untouched.
- `sourdough_slice.json:8,11`: `revenue_per_request: 0.002` kept, endpoints untagged, `client` dict exactly as specified — slice pass tests stay on the old revenue path (gate green confirms).
- Docs bullet present under the business model table (`docs/02-core-loop.md:76`).
- `configure()` defaults match spec (subscribers 0.0, monthly_fee 0.0, billing_interval 0, tpm INF); payout is float math; no randomness; state lives in the model instance; `sim/` purity preserved.

## Findings
- None blocking. No leftover debug code. Note (not a finding): with `ticks_per_month` absent the payout is 0.0 via INF, per spec; a zero-valued `ticks_per_month` in data would yield an INF payout, but data validation is out of scope here and no level does this.
