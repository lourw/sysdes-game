Status: done
Gate: PASS (lint, test)
## Changed
- `sim/economy.gd` (new): `Economy extends RefCounted` — `cash` from `starting_cash`, `monthly` ($/month sum), `_tpm` from `ticks_per_month` (default INF); `settle(revenue, charges)` = `cash += revenue - monthly/_tpm - charges`; `static usage_charge(sims)` sums `gb_served * CdnSim.PRICE_PER_GB` over CdnSims and `msgs_served * QueueSim.PRICE_PER_M_MSGS / 1e6` over QueueSims. Named `usage_charge` to stay clear of the `_cost(` ban in simulator.gd.
- `sim/components/queue.gd`: added `const PRICE_PER_M_MSGS := 0.40`, `var msgs_served: float = 0.0` and a `report(metrics)` mirroring CdnSim — stores `throughput` and returns `{"msgs_served": ...}`.
- `sim/simulator.gd`: replaced `_cash`/`_monthly` with `var _econ: Economy`, created in `_init` before the node loop; the node loop and `add_app` now add to `_econ.monthly`; the tick settle is `revenue = (emitted - errors) * revenue_per_request` then `_econ.settle(revenue, Economy.usage_charge(_sims))` and `snap.cash = _econ.cash`. Local `tpm` dropped.
- `tests/sim/test_economy.gd` (new): five hand-computed tests per the packet.
## Tests
- `test_running_costs_burn`: monthly burn `100 − 370/600` with no revenue/usage.
- `test_cdn_usage`: 1000 req/s → 0.076 GB × $0.08 via `Economy.usage_charge`.
- `test_queue_usage`: 500k msgs → $0.20 at $0.40/M.
- `test_cdn_charged_in_a_run`: full run settles `100 − 100/600 − 0.076×0.08` cash.
- `test_booting_server_and_queue_charged`: queued `add_app` charges the booting second $50 server this tick (total $170/month) and queue msgs from `snap.nodes["queue"]["msgs_served"]` are deducted; msgs > 0 asserted.
- Focused run and full gate (`factory gate --item 31 --task 1`: lint, test) pass; existing cash tests untouched and green.
## Follow-ups
- The packet's "keep" items — `_node_costs` + refund logic, the Operation surcharge (`extra`) loop, and the patch penalty — do not exist at this worktree's HEAD (97f1837, 12 commits behind main; the packet's line refs 197-233/486-504 describe main's simulator.gd). Nothing to keep here; `settle` is called with `usage_charge` only. Whoever lands the operations/patch work onto `_econ` must pass its `extra` as `settle`'s `charges` and take the patch penalty off `_econ.cash` after settling. Expect a merge conflict in `simulator.gd` against main.
- Generated `sim/economy.gd.uid` and `tests/sim/test_economy.gd.uid` are present, untracked, ready for the scheduler's commit.
- Revenue formula kept as-is per packet; T4 replaces it.
