## Goal
Extract the cash math from `sim/simulator.gd` into a new pure `sim/economy.gd` that charges running costs for every node (booting ones included) plus usage costs (CDN GB, queue messages), per docs/03 §8. Revenue keeps the current `revenue_per_request` formula in this task; T4 replaces it.

## Read first (only these; use the line ranges)
- `sim/simulator.gd:21-23`: `_cash`, `_monthly`, `_node_costs`.
- `sim/simulator.gd:46-55`: `_init` adds each node's cost.
- `sim/simulator.gd:197-233`: `charge_running`, `remove_running`, `remove_node_now`, which change `_monthly`.
- `sim/simulator.gd:486-504`: the per-tick settle, Operation surcharge and patch penalty.
- `sim/components/cdn.gd:9-13`: `PRICE_PER_GB` and `gb_served`.
- `sim/components/cdn.gd:36-41`: the `report()` meter to mirror for the queue.
- `sim/components/queue.gd:1-34`: gets the message meter.
- `docs/03-simulation-model.md:320-333`: settle pseudocode.
- `tests/sim/test_cdn_billing.gd:1-28`: test style.

## Do
- Create `sim/economy.gd`: `class_name Economy extends RefCounted`, static types throughout:
  - `var cash: float`, `var monthly: float = 0.0` (sum of $/month), `var _tpm: float`.
  - `_init(level: Dictionary)`: cash from `starting_cash` (default 0.0), `_tpm` from `ticks_per_month` (default INF).
  - `func settle(revenue: float, charges: float) -> void`: `cash += revenue - monthly / _tpm - charges`.
  - `static func usage_charge(sims: Dictionary) -> float`: sum `gb_served * CdnSim.PRICE_PER_GB` over `CdnSim`s and `msgs_served * QueueSim.PRICE_PER_M_MSGS / 1000000.0` over `QueueSim`s.
  - Do NOT name it `usage_cost`: `test_simulator_has_no_type_checks` bans the text `_cost(` in `simulator.gd`.
- `sim/components/queue.gd`: add `const PRICE_PER_M_MSGS := 0.40`, `var msgs_served: float = 0.0` and a `report(metrics)` that stores `throughput` in `msgs_served` and returns `{"msgs_served": msgs_served}`.
- `sim/simulator.gd`: replace `_cash` and `_monthly` with `var _econ: Economy`, created in `_init` BEFORE the node loop. Every `_monthly` becomes `_econ.monthly`; every `_cash` becomes `_econ.cash`. Keep `_node_costs` and its refund logic as they are.
- In `step()`, keep the Operation surcharge loop (`extra`), then call `_econ.settle(revenue, Economy.usage_charge(_sims) + extra)` with `revenue = (emitted - errors) * revenue_per_request`. Drop the local `tpm`. The patch penalty still comes off `_econ.cash` after settling, then `snap.cash = _econ.cash`.

## Verify
- New `tests/sim/test_economy.gd`, hand-computed:
  1. `test_running_costs_burn`: `Economy.new({"starting_cash": 100.0, "ticks_per_month": 600.0})`, `monthly = 370.0`, `settle(0.0, 0.0)` → cash `100.0 - 370.0 / 600.0`.
  2. `test_cdn_usage`: a "cdn" from `ComponentRegistry.create("cdn", {}, {})`, `report({"throughput": 1000.0})` → charge `1000.0 * 0.95 * 80.0 / 1000000.0 * 0.08`.
  3. `test_queue_usage`: a "queue" built the same way, `report({"throughput": 500000.0})` → charge `0.20`.
  4. `test_cdn_charged_in_a_run`: client → cdn → app (size M, $100/month), flat 1000 req/s, 600 ticks/month, starting cash 100, no `revenue_per_request`. One step → cash `100.0 - 100.0 / 600.0 - 0.076 * 0.08`.
  5. `test_booting_server_and_queue_charged`: client → app (S, $50) → queue ($30) → worker ($40), flat 100 req/s, 600 ticks/month, starting cash 100; queue an `add_app` on the app, then one step. Read `msgs` from `snap.nodes["queue"]["msgs_served"]` and assert it is > 0; cash is `100.0 - 170.0 / 600.0 - msgs * 0.40 / 1000000.0` (the booting server adds a second $50).
- `factory test tests/sim/test_economy.gd` must pass, then the full gate. Existing cash tests (boot cost, remove, blue-green, patch deadline) must stay green unchanged.

## Constraints
- Expected size: ~80 changed lines plus tests, across 4 files. Commit the generated `.uid` files. Stop and report if it's much bigger.
- `sim/` stays pure; no global rand.
- Don't touch: `sim/snapshot.gd`, `sim/operations/`, `sim/level.gd`, `sim/level_validator.gd`, `game/`, `data/`.

## Out of scope
- Business models or any change to the revenue formula (T2-T4)
- Debt event, star cap, latency conversion (item 032)
- Replacing prices with calibration data (item 039)
