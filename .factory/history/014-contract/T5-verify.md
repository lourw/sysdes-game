Verdict: PASS

## AC check
- AC1: ✅ All four types (client/lb/app/db) plus `replica` are registered in
  `sim/components/registry.gd:6-12` and instantiate via
  `ComponentRegistry.create` with no type-string checks in component code.
  The amp rule is polymorphic (`edge_multiplier` keys off `to.is_sink()`,
  app_sim.gd:26) and the sink rule is `DbSim.is_sink()` — equivalent to
  simulator.gd's `SINKS = ["db","replica"]` (simulator.gd:7,106). Tests in
  tests/sim/test_components.gd cover every packet Verify bullet with
  hand-computed numbers (amp 1.2 = 0.9+3×0.1, rho 400/300, tables).
  `factory test tests/sim/test_components.gd` PASS; `factory gate --item 14
  --task 5` PASS (lint + full test suite).
  Note: the simulator loop itself still has type checks — rewriting it is
  explicitly T3, out of scope here.

## Findings
- [nit] `sim/components/registry.gd:11`: comment "same tables today" is true
  for mu/latency but not cost — simulator.gd `_cost` (simulator.gd:147-153)
  charges a replica $0 via fallback, while DbSim charges the db table. This
  matches docs/03-simulation-model.md:331 ("Read Replica … same as DB size"),
  so the new behavior is the documented one; when T3 wires the registry into
  the loop, replica monthly cost changes from $0 to $150/300/600. Worth a
  line in T3's packet so the economy shift is intentional.

Notes: tables and amp cross-checked against simulator.gd:81-82,137-161 and
docs/03 §9 table — exact match. RefCounted purity and static types hold.
`.uid` files committed (dacccec, tracked at HEAD). Diff is 3 files + tests
(94 insertions), within budget; simulator.gd/snapshot.gd/game/ untouched;
no debug leftovers; tests are not tautological (independent literals,
assert_almost_eq at 1e-9).
