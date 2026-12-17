Status: done
Gate: PASS (lint, test)
## Changed
- `sim/simulator.gd`: per-tick economy (§8) — cash starts at the level's `starting_cash`, each `step()` adds successful requests (emitted − errors) × `revenue_per_request` and subtracts Σ monthly node cost × `count` / `ticks_per_month`; cash may go negative. New `_cost()` static with the §9 monthly table (LB 20, App S/M/L 50/100/200, DB S/M/L 150/300/600; other types 0). Missing `ticks_per_month` defaults to INF, so costless level dicts (T1 tests) keep cash at 0.
- `tests/sim/test_simulator.gd`: two new tests with hand-computed numbers.
## Tests
- `test_cash_after_one_tick` in `tests/sim/test_simulator.gd`: stable 100 req/s design (client→lb→app S→db M), starting_cash 1000, revenue $0.01/req, ticks_per_month 600 → cash = 1000 + 100×0.01 − (20+50+300)/600 = 1000.383333 after one tick.
- `test_errors_earn_nothing` in `tests/sim/test_simulator.gd`: dead-end app, error_rate 1.0 → zero revenue, cash = 100 − 50/600 = 99.916667 (burn only).
## Follow-ups
- The packet named only LB 20 / App S 50 / DB M 300; I took the other sizes from the docs §9 table (source of truth) rather than inventing fallbacks. Boss debt event (`was_in_debt`, ★★ cap) and usage costs are §8 features not in this slice.
- `ticks_per_month` missing means "no burn"; if a level should instead fail loudly on a missing key, that's a later call.
