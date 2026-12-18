Verdict: PASS

## AC check
- AC1: ✅ `test_split_proportional_to_flow` asserts `totals.size() == 200`, `visits["client"] == 200`, `visits["db"] == 200`, and the app0/app1 split within [75,125] each at seed 7; `test_times_match_hand_math`, `test_deterministic`, `test_endpoint_attribution` cover times, reproducibility, and tagging. All pass; full gate (lint + test) passes.

## Spec conformance (sim/tracers.gd)
- Constants, signature, return shape match the packet. Start-node split is largest-remainder with earliest-source tie-break and even split at zero total rate (`_starts`, sim/tracers.gd:37-83). Endpoint drawn first per tracer (sim/tracers.gd:27), exponential wait `-m*log(1-rng.randf())` with `0.0` when `m <= 0` (sim/tracers.gd:98-99), proportional branch pick with one draw + `EDGE_LATENCY` per hop (sim/tracers.gd:108-116), `visits` incremented on entry including start (sim/tracers.gd:95). Purity holds: `RefCounted`, static funcs, rng passed in, no global `randf`/`randi` (all three call sites use `rng.`).

## Findings
- [nit] `tests/sim/test_tracers.gd:66-68`: the branch-proportionality test uses 50/50 weights, so a uniform (non-proportional) branch pick would also pass. Packet-specified design, and the implementation is genuinely weighted (sim/tracers.gd:111-115); a 200/50-weight variant would harden it.
- [nit] `sim/tracers.gd`: 234 changed lines vs the packet's ~75 estimate (mostly doc comments + the largest-remainder block). No behavioral scope creep — no simulator wiring, percentiles, per-endpoint aggregation, or hop recording; `simulator.gd`/`snapshot.gd`/`game/` untouched.
- Note (not a defect): the packet's hand-math constant 0.044 is wrong; its own components sum to 0.001+0.02+0.01+3×0.001 = 0.034. The test's `MIN_TOTAL := 0.034` matches the real `base_latency` values (client 0.0, lb 0.001, app 0.02, db 0.01) — the builder corrected the packet, correctly.

Tests: `factory test tests/sim/test_tracers.gd` → PASS; `factory gate --item 21 --task 1` → PASS (lint, test).
