Status: done
Gate: PASS (lint, test)
## Changed
- `sim/components/component_sim.gd`: new `ComponentSim` base contract (RefCounted, static types) — `model`/`base_latency`/`monthly_cost` defaults matching simulator.gd fallbacks, `_mu` db-like fallback table, `is_source`/`is_sink`/`source_rate`/`edge_multiplier`.
- `sim/components/registry.gd`: new `ComponentRegistry` with empty `TYPES` map and `create()` falling back to `ComponentSim` for unknown types.
- `docs/03-simulation-model.md`: sentence after the contract code block noting the current scalar-rate subset and that `accepts`/`process`/`max_concurrency` arrive with request classes.
- `tests/sim/test_components.gd`: new tests (written first, seen failing).
- `sim/components/*.uid`: Godot-generated, committed alongside the scripts.
## Tests
- `test_registry_unknown_type_uses_base_defaults` in `tests/sim/test_components.gd`: unknown type → base class with mu 1200.0, servers 2, base_latency 0.01, monthly_cost 0.0, non-source, non-sink, edge_multiplier 1.0.
- `test_base_model_step_hand_computed` in `tests/sim/test_components.gd`: model.step(600.0) → rho 0.25 (600/2400), throughput 600.0.
- `factory test tests/sim/test_components.gd`: PASS. `factory gate --item 14 --task 1`: PASS (lint, test).
## Follow-ups
- None. Concrete types (T2/T5) fill `TYPES`; T3 rewires the loop; request classes extend the contract.
