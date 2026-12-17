Verdict: PASS

## AC check
- AC1: ⚠️ weak test — by design of this task. Client and LB now run through
  `ComponentSim` (`test_client_component_via_registry`,
  `test_lb_component_via_registry` prove registry dispatch, `_mu` override,
  `is_source`/`source_rate`), and those tests are non-tautological: dropping a
  registry entry or breaking the `_mu` override fails them. App/DB and the
  simulator-loop switch are explicitly T3 per the packet, so no type-check-free
  loop exists yet to test. Nothing testable was left untested in T2's scope.

## Evidence
- `factory test tests/sim/test_components.gd` → PASS (4s).
- `factory gate --item 14 --task 2` → PASS lint, PASS test.
- Numbers cross-checked against `sim/simulator.gd:137-159` (`_mu`: client INF,
  lb 50000; `_cost`: lb 20.0, client 0.0; `_base`: client 0.0, lb 0.001).
- Hand-computed math re-derived against `sim/node_model.gd`: client
  step(400) → rho = 400/INF = 0.0, throughput = min(400, INF) = 400;
  lb step(25000) → rho = 25000/50000 = 0.5. Correct.
- `Traffic.new(level, 7)` noise defaults to 0 (`sim/traffic.gd:15`), so
  `source_rate(5, ...) == 400.0` is a real curve read, not a tautology.
- Purity/static types: both new classes are RefCounted descendants, no Node
  references, all signatures typed. `.uid` files committed. Diff touches only
  the 5 allowed files; `simulator.gd`, `snapshot.gd`, `game/` untouched.
- 70 insertions vs ~55 estimate — close enough, not scope creep.

## Findings
- [nit] `sim/components/registry.gd:5-9`: packet asked for bare
  `{"client": ClientSim, ...}`; builder used `preload(...)` with a comment
  claiming "Godot 4.7 rejects bare class_name ids in a const dict". No cycle
  exists here that would force this, so the comment's justification may be
  inaccurate; behavior is equivalent and the safer idiom, so accept. Fix:
  soften or drop the version-specific claim if the packet's form in fact works.

No blocking findings. AC1 closes fully only after T3 switches the loop over.
