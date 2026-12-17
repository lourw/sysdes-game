Verdict: PASS

## AC check
- AC1: ✅ `test_single_server_half_load` (wait 0.0100, latency 0.0200) and `test_two_servers_at_80_percent` (wait 0.0181 ± 0.000181 = 1%) use independent hand-computed constants; I re-derived both (exp sqrt(6)-1 ≈ 1.44949, 0.8^1.44949 ≈ 0.72364, wait ≈ 0.018091). A wrong exponent (e.g. sqrt(2c)) yields 0.0200, far outside tolerance → test fails. Formula in sim/node_model.gd:37-38 matches the packet formula exactly, incl. rho clamp `minf(rho, 0.99)` inside the formula only (reported `rho` unclamped). Zero-capacity branch (sim/node_model.gd:22-31) returns before `1.0/mu` and `rate/capacity`, covering both `servers=0` and `mu=0` without division by zero — proven by `test_zero_capacity_has_no_nan` (throughput 0, dropped=rate, no NaN/Inf).
- Focused `factory test tests/sim/test_node_model.gd`: PASS. `factory gate --item 4 --task 1` (lint + full test): PASS. GUT config collects tests/ recursively with test_ prefix, so the file is genuinely collected.

## Findings
- [nit] `tests/sim/test_node_model.gd`: no test exercises the 0.99 clamp / above-saturation path. Scenario: delete `minf(rho, 0.99)` in sim/node_model.gd:36 and call `step(250.0)` on a 100-capacity node → wait goes negative (1-rho = -1.5), no error; all three current tests still pass. CLAUDE.md wants a test for every new sim behavior; the packet's Verify list omitted it, so nit only — add a rho>1 case in T2 when backlog/drops land.
- Scope clean: only the two packet files (+ Godot-generated .uid). No backlog/drop logic smuggled in (dropped=0.0, backlog=0.0, left for T2 as specified). `dt` unused but required by the packet signature and documented. sim/ stays pure RefCounted (lint passes).
