Status: done
Gate: PASS (lint, test)
## Changed
- `sim/components/client_sim.gd`: new `ClientSim extends ComponentSim` — mu INF, base_latency 0, monthly_cost 0, `is_source()` true, `source_rate` forwards to `traffic.rate_at(tick)`; matches simulator.gd's client numbers exactly.
- `sim/components/lb_sim.gd`: new `LbSim extends ComponentSim` — mu 50000.0 for every size, base_latency 0.001, monthly_cost 20.0.
- `sim/components/registry.gd`: filled `TYPES` with client/lb. Packet's literal `const TYPES := {"client": ClientSim, "lb": LbSim}` fails to parse on this project's Godot 4.7.2 ("Assigned value for constant "TYPES" isn't a constant expression"), so entries use `preload("res://sim/components/...")`, which is a constant expression; `create()` is unchanged.
- `tests/sim/test_components.gd`: two new tests (written first, seen failing with base-class fallback values).
- `sim/components/client_sim.gd.uid`, `sim/components/lb_sim.gd.uid`: Godot-generated, left untracked for the scheduler commit.
## Tests
- `test_client_component_via_registry` in `tests/sim/test_components.gd`: registry returns a source; `source_rate(5, Traffic.new(level, 7)) == 400.0`; `model.mu == INF`; `step(400.0)` gives rho 0.0, throughput 400.0 (infinite capacity).
- `test_lb_component_via_registry` in `tests/sim/test_components.gd`: lb mu 50000.0 with size "L" ignored, base 0.001, cost 20.0; hand-computed `step(25000.0)` rho 0.5.
## Follow-ups
- Next task's AppSim/DbSim should use the same preload form in `TYPES`; if the T1 doc note or a future packet insists on bare class-name consts, that needs a Godot-version decision — 4.7.2 here rejects them.
- Note for packet authors: a run immediately after adding a new `class_name` script can fail with stale-parse errors until the import pass lands; the second run is clean (test.sh does import).
