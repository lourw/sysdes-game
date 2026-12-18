Verdict: PASS

## AC check
- AC1: ✅ `test_run_leaves_the_callers_design_alone` (tests/sim/test_remove_operation.gd:88) builds client→app_a/app_b→db, snapshots `JSON.stringify(d.to_dict())`, queues `remove` of app_b plus a big-bang `config_deploy`, steps twice, asserts the caller's text is unchanged AND `sim.live_design()` has no app_b. Not tautological: pre-fix `_design = design` aliased the caller, so `remove_node` (simulator.gd:236) and the big-bang edge/config writes (simulator.gd:311-316) would mutate `d` and the stringify assert would fail. Focused file passes fresh (`factory test`).
- AC2: ✅ `test_same_design_object_replays_identically` runs twice from the same `d`/LEVEL/seed with a `remove` queued at tick 1 and compares `JSON.stringify(step().to_dict())` for ticks 0-4; the remove applies during tick 1 (per test_remove_stops_cost_next_tick), so the first post-remove tick is compared. Pre-fix, run 1 mutates `d`, so run 2's tick-0 snapshot (no app) differs and tick 0 fails.

## Evidence
- sim/simulator.gd:29 `_design = design.duplicate_design()`; node loop (:46-47), `topo_order()`/`version` (:54-55) all use `_design`; the `design` param is referenced only for the copy.
- `live_design()` at sim/simulator.gd:58-61 with explicit read-only comment.
- `duplicate_design()` (design.gd:108) is a true deep copy: `to_dict()` uses `nodes.duplicate(true)`/`edges.duplicate(true)`, `from_dict` re-duplicates props.
- docs/03 §7b sentence added; matches packet wording.
- test_simulator.gd:219-228 mid-run edit switched to `sim.live_design()`; expected numbers untouched.
- Scanned every test file passing a variable design to `Simulator.new`: all mutations happen before construction; only the updated test_simulator.gd case edits live.
- Constraint held: diff touches only docs, sim/simulator.gd, tests (~64 added lines); `game/` untouched.
- `factory gate --item 99 --task 1`: PASS (lint, test).

## Findings
- none blocking.
- [nit] design.gd:90-95: `to_dict()` hardcodes `version: 1`, so the run's copy carries a rebuilt version rather than the caller's. Harmless here (the sim only compares `_design.version` to itself), but a future caller comparing `live_design().version` to the launch design's version would be misled. No action needed for this task.
