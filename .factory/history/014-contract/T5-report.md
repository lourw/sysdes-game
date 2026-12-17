Status: done
Gate: PASS (lint, test)
## Changed
- `sim/components/app_sim.gd`: new `AppSim extends ComponentSim` — mu S/M/L 300/700/1500, base_latency 0.02, monthly_cost S/M/L 50/100/200 (fallback 50.0), `_amp = read_share + 3*(1-read_share)` computed in `_init` from `level.read_share` (default 1.0), `edge_multiplier(to)` returns `_amp` for sinks else 1.0. Matches simulator.gd:81-82 and the app tables at simulator.gd:137-155.
- `sim/components/db_sim.gd`: new `DbSim extends ComponentSim` — mu S/M/L 500/1200/3000, base_latency 0.01, monthly_cost S/M/L 150/300/600, `is_sink()` true (sink rule now lives on the contract).
- `sim/components/registry.gd`: `TYPES` now includes `"app": AppSim`, `"db": DbSim`, `"replica": DbSim` (preload form, same Godot 4.7 const-expression workaround as T2).
- `tests/sim/test_components.gd`: three new tests, written first and seen failing against the base-class fallback.
- `sim/components/app_sim.gd.uid`, `sim/components/db_sim.gd.uid`: committed (dacccec) per packet.
## Tests
- `test_app_component_via_registry`: app S numbers (mu 300 / base 0.02 / cost 50), amp 0.9+3×0.1=1.2 on the app→db edge, 1.0 to non-sinks, and 1.0 when `read_share` is absent.
- `test_app_load_hand_computed`: app S model `step(400.0).rho == 400/300`.
- `test_db_component_via_registry`: db M (mu 1200 / base 0.01 / cost 300) `is_sink()`; replica reuses db tables (S mu 500, `is_sink()`).
- `factory test tests/sim/test_components.gd`: PASS. `factory gate --item 14 --task 5`: PASS (lint, test).
## Follow-ups
- Docs: no change needed — docs/03 already describes the contract and the scalar-rate subset; amp/sink rule are the same behavior simulator.gd does today, T3 moves the loop onto it.
- Unknown-size fallbacks follow the packet literally (app cost defaults 50.0, db cost defaults 300.0, db mu defaults 1200.0); simulator.gd's `.get(size, default)` values match, so no divergence.
