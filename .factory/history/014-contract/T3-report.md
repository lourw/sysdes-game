Status: done
Gate: PASS (lint, test)
## Changed
- `sim/simulator.gd`: loop now drives `ComponentSim` objects from `ComponentRegistry` — deleted `SINKS`, `_mu`, `_cost`, `_base`; `_models` → `_sims: Dictionary` (id -> ComponentSim, built via `ComponentRegistry.create(str(n["type"]), n, _level)`); monthly cost comes from `sim.monthly_cost` in `_init` and `_apply_actions`; `_advance_boots` bumps `_sims[id].model.servers`; traffic injection uses `is_source()`/`source_rate(tick, _traffic)`; forward pass uses `sim.model.step(...)`, `sim.base_latency`, `sim.is_sink()` and `split * sim.edge_multiplier(_sims[d])` (amp/type branch gone, AppSim owns amp); `_p99` reads `float(_sims[id].base_latency)`; header comment updated. No type-string checks remain.
- `tests/sim/test_simulator.gd`: added `test_simulator_has_no_type_checks` (written first, seen failing on all 8 tokens). Existing tests untouched.
## Tests
- `test_simulator_has_no_type_checks` in `tests/sim/test_simulator.gd`: proves simulator.gd contains no quoted type literals ("client"/"lb"/"app"/"db"), no `SINKS`, and no `_mu(`/`_cost(`/`_base(` helper calls.
- `tests/sim/test_simulator.gd` and `tests/sim/test_slice_level.gd` pass unchanged — refactor is behavior-preserving (saturation numbers, edge amp 1.2, boot timing, replay byte-identity, economy).
- `factory gate --item 14 --task 3`: PASS (lint, test).
## Follow-ups
- Packet's literal forbidden-substring list (`_mu`, `_cost`, `_base` as bare substrings) is unsatisfiable alongside its own mandated code: `_mu` matches inside `edge_multiplier(`, `_cost` inside `monthly_cost`, and `"app"` inside `_apply_actions`/`"add_app"`. I asserted quoted type literals and helper *calls* (`_mu(` etc.), which captures the intent without false positives; a later packet may want to pin this wording.
- Docs unchanged: docs/03 already describes the ComponentSim contract (T1); this task only made simulator.gd match it.
