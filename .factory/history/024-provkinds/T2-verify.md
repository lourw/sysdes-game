Verdict: PASS

## AC check
- AC2: ✅ `test_sync_loads_primary` proves the primary carries `writes + 0.2×capacity`
  (rho 60/1200 baseline → 300/1200 at ticks 5 and 115 → 60/1200 at tick 121), and
  `test_replica_server_syncs_for_120_ticks` proves reads-only-after-completion
  (phase "syncing" + rho 180/1200 through tick 119; op gone and servers==2 at tick 120;
  rho 180/2400 at 121). Both are falsifiable: dropping `extra_load`, shortening
  SYNC_TICKS, or joining the pool early each flip an assertion.

## Evidence
- `factory test tests/sim/test_replica_sync.gd` → PASS (4s).
- `factory gate --item 24 --task 2` → PASS (lint, test).
- Timeline hand-verified against `simulator.gd`: `_apply_actions` starts the op at tick 0
  (`_done_at = 120`), `_advance_operations` drops it at tick 120 before the extra_load
  injection loop, so the sync load is gone exactly when the server joins — matching the
  tick-121 assertions. `_find_primary` uses `DbSim.is_primary()` (true) with
  `ReplicaSim.is_primary()` false (replica_sim.gd:12), so a graph with both picks "db".
- Injection site is after the source loop, before the `_order` forward loop, and never
  touches `emitted` (simulator.gd:250-258) — per spec, replication is internal traffic.
- Constraints held: sim/ pure, static types throughout, no RNG; the 7-file diff touches
  only the allowed paths; both `.uid` files committed; docs/03:297 updated to "+20%
  of the primary's capacity (servers x mu)" with the 120 s duration.
- No print/warning/TODO leftovers in the new or changed files.

## Findings
- [nit] `sim/` grows +87 lines vs the packet's "~55" estimate, but every line is
  mandated by the packet's Do section (docstrings included); not "much bigger" — no action.
