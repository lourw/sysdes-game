Verdict: PASS

## AC check
- AC1: ✅ test_saturated_db_chain — asserts exact steps[0] {db, tick 12, saturation, 1.4} (hand-computed: rho 1.4 at breach tick), exact final step {p99, 0.160}, size >= 2. Fails if root step, p99 step, or values break.
- AC2: ✅ test_crash_is_root_when_it_precedes — db unhealthy ticks 8-12; asserts exact steps[0] {db, 12, crash, 0.0}. Removing _crashed_before or flipping the branch yields kind "saturation" and fails. Plus test_explain_no_failure_returns_empty covers the empty-window guard.
- Gate: factory test tests/sim/test_cause_chain.gd PASS; factory gate (lint+test) PASS. Hand-traced both fixtures independently (WINDOW=10, peak tick 12, db is an edge sink) — matches implementation.

## Findings (FAIL only if at least one is blocking)
- [nit] `sim/cause_chain.gd:92`: _next_node's "highest rate wins, ties -> first edge" selection is untested — the fixture root (db) has no outgoing edges, so path is always [db]. Scenario: _next_node returning the lowest-rate edge (or ignoring rates) passes the whole suite. Acceptable per packet (its Verify listed only these 3 fixtures), but a mid-graph chain test would close the gap.
- [nit] `sim/cause_chain.gd:40`: diff is +144 lines vs the packet's ~70 estimate. Excess is doc comments and defensive code (empty-root branch at :49, cycle guard at :82); no scope creep beyond the packet's files or behavior — noting only because the packet asked to flag size.

Checked clean: only the 2 allowed files touched (T1 tests +56/-0, scorer/snapshot/game untouched); all funcs static with typed locals; RefCounted, no randomness (lint passes); no debug prints; null-safe .get defaults on snapshot dicts; steps read at snapshot w["tick"] for both values and edge rates, matching spec.
