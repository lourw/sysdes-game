Verdict: PASS

## AC check
- AC3: ✅ `sim/simulator.gd:77` guards recompute on `_design.version != _order_version`. `test_version_tracks_graph_changes` (test_design.gd:34) hand-counts 0→5 across add_node/add_edge/remove_edge/remove_node; `test_refused_ops_leave_version_unchanged` (test_design.gd:49) fails if any refusal path (duplicate, self-loop, unknown, cycle rollback, no-op remove_edge) bumps version; `test_order_cache_in_sync_after_step` and `test_mid_run_graph_change_recomputes_order` (test_simulator.gd:196,204) prove the cache stays in sync and a mid-run node reaches the snapshot. Focused tests PASS; full gate (lint+test) PASS.

## Findings
- [nit] `sim/simulator.gd:77`: no test distinguishes "recompute only when changed" from "recompute every step" — making the guard unconditional passes all tests (the mid-run test needs recompute, not its absence). The version tests plus the visible guard pin the contract; a white-box probe (e.g. clear `sim._order` while versions match, step, assert empty snapshot) would close the gap. Perf-only regression risk.
- [nit] `sim/design.gd:25`: `remove_node` bumps `version` unconditionally, so removing a nonexistent id dirties the cache (one spurious recompute). Matches the packet's explicit instruction ("Increment it in add_node and remove_node") and nothing calls remove_node mid-run; noted only because it contradicts the "real graph change" comment on line 9.
- [nit] Stale packet, not a defect: the "Only one primary database can take writes" branch (packet cites design.gd:33-36) does not exist in the codebase (`rg -in primary sim/` → no matches), so its verify bullet is untestable; no increment precedes any refusal path anyway, satisfying the instruction. Likewise `_models`/`NodeModel`/`_mu` don't exist; the builder correctly adapted to the real `_sims`/`ComponentRegistry.create`, mirroring `_init` (simulator.gd:31 vs :83).

Scope: 4 files, +60 lines, matches packet budget; no `game/`, `sim/components/`, or docs changes; no debug code; mid-run nodes correctly get no `_monthly` accounting per packet.
