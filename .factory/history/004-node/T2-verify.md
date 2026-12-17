Verdict: PASS

## AC check
- AC2: ✅ `test_overload_grows_backlog` (backlog 50→100 across steps, wait 0.5→1.0) and `test_backlog_drains` (rate 50 drains backlog 100→50, throughput 100). Hand-recomputed: raw = backlog + (rate−C)·dt; drained clamped to [0, backlog]. Backlog is instance state, so a non-persisting impl fails the second-step assert — not tautological.
- AC3: ✅ `test_full_queue_drops`: max_queue=20, rate 150 → backlog clamped 20, dropped = (50−20)/1 = 30, throughput capped at C. Matches packet numbers exactly.

## Findings (FAIL only if at least one is blocking)
- [nit] `sim/node_model.gd:47`: wait is discontinuous at rho=1 (Sakasegawa at rho=0.99 is ~1.0+ while rho=1 with empty backlog gives 0). This is exactly the packet's prescribed rule ("backlog > 0 or rho >= 1 → wait = backlog/C"), so no action; flag only if later UI shows jumpy latency at the boundary.
- No blocking findings. Edge cases verified: dt=0 guard (no div-by-zero), overflow unreachable when rate < capacity so throughput never exceeds C, drained never exceeds backlog, stable-path T1 tests untouched and passing. `factory test tests/sim/test_node_model.gd` PASS (uncached, 6 tests); `factory gate --item 4 --task 2` PASS (lint+test). Diff confined to the 2 packet files, ~65 lines.
