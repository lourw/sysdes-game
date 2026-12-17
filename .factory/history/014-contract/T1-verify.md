Verdict: PASS

## AC check
- AC1: ⚠️ weak test (by design) — "Client, LB, App and DB run through ComponentSim with no type checks in the simulator loop" is the ticket-level end state; the packet explicitly defers concrete types to T2/T5 and the loop rewire to T3, and forbids touching `sim/simulator.gd` in T1. What T1 can prove is proven: `test_registry_unknown_type_uses_base_defaults` shows the registry dispatches on a type string and callers use only contract methods (`is_source`/`is_sink`/`source_rate`/`edge_multiplier`) with zero type-string branching in `sim/components/`, and `test_base_model_step_hand_computed` proves the contract wires `count`/`size` into `NodeModel` correctly. Re-verify AC1 end-to-end at T3.

## Checks run
- `factory test tests/sim/test_components.gd` → PASS (fresh run)
- `factory gate --item 14 --task 1` → PASS (lint + test)

## Evidence
- `sim/components/component_sim.gd` and `registry.gd` match the packet contract verbatim; all 3 new `.gd` files have committed `.uid`s.
- `_mu` fallback `sim/components/component_sim.gd:19` matches simulator.gd's db-like table (`sim/simulator.gd:144`: S 500 / M 1200 / L 3000, default 1200) — comment is accurate.
- Hand-computed test verified against `sim/node_model.gd:21`: capacity = 2×1200 = 2400, rho = 600/2400 = 0.25, throughput = min(600, 2400) = 600. Test would fail if fallback class, mu table, or count→servers wiring broke — not tautological.
- Purity: only RefCounted bases; no Node/get_tree/game/preload refs in `sim/components/`; static types throughout.
- Scope: 72 new lines + 3 uids vs ~80 budget; `simulator.gd`, `snapshot.gd`, `game/` untouched; doc sentence added at `docs/03-simulation-model.md:131` right after the contract block, same commit.

## Findings
- none blocking; no nits. `registry.gd:10` returns `script.new(...)` (Variant) from a `-> ComponentSim` function — an implicit downcast that is the packet's own prescribed pattern and runtime-checked; acceptable.
