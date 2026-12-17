## Goal
The slice earns and spends money each tick.
## Read first
- `docs/03-simulation-model.md:294-316`
- `sim/simulator.gd`
## Do
- Level keys: `starting_cash`, `revenue_per_request`, `ticks_per_month`.
- Per tick: add successful requests * revenue, subtract the sum of monthly node costs / ticks_per_month. Monthly costs: LB 20, App S 50, DB M 300, multiplied by `count`.
- Cash may go negative.
## Verify
- `test_cash_after_one_tick`: hand-computed value for a 100 req/s design.
- `test_errors_earn_nothing`.
## Constraints
- ~40 lines across 2 files.
