Verdict: PASS

## AC check
- AC1: ✅ `test_blue_green_doubles_cost_and_switches_in_one_tick` asserts per-tick cash deltas: tick 1 = 2×100/600 (doubling starts), ticks 2..95 = 200/600, tick 96 = 100/600 (doubling ends at retire), plus an end-to-end total `cash ≈ 1000 − (100 + 95×200 + 100)/600`. Capacity never dips: rho ≈ 400/600 asserted every tick 0..65 (old pool untouched — `advance()` removes nothing before switch) and stays 400×0.7/600 through switch and retire. Dropping the double-charge, retiring early/late, or dipping capacity breaks a specific assert.
- AC2: ✅ switch half tested: rho is ≈400/600 at tick 65 and ≈400×0.7/600 at tick 66 (`_switch_at` = 1+65) — the release lands 100% in one tick via `apply_release` (`tests/sim/test_blue_green.gd:52-54`); phase transitions booting→switched→in_rotation asserted. The "rollback switches back" half is explicitly T2 scope per the packet ("do NOT add it here"), so no T1 test exists or should.

## Evidence
- `factory test tests/sim/test_blue_green.gd` PASS; `factory gate --item 26 --task 1` PASS (lint + full test suite).
- API semantics verified against source: `move_servers(id, 0)` returns current pool size (`sim/simulator.gd:125-129`); `charge_running` bills one instance's `monthly_cost` (`sim/simulator.gd:82-89`, per-instance per `sim/components/component_sim.gd:9`); `remove_running` no-ops when the node bucket is gone, so `on_cancelled` + `remove_node_now` cannot double-refund (`sim/simulator.gd:92-104`). Lifecycle (`_apply_actions` → start before that tick's model step, `_advance_operations` → advance/boot_remaining) matches the packet's tick arithmetic; `booting == [65]` at tick 1 is `_switch_at − tick`.
- Cancel path tested: remove mid-deploy → delta 0 at ticks 4 and 5, ops empty, no error.
- Purity/scope: no `randf`/`randi`/`Node`/`get_tree`/debug prints in the new files; diff is exactly the 3 promised files + 2 `.uid`; `game/`, levels, validator untouched; implementation matches docs/03 §7b "Blue-green deploy" row; `LEVEL`/`_two_server_app` copied verbatim from `test_rolling_deploy.gd` (diff clean).

## Findings
- [nit] `sim/operations/blue_green.gd:33`: loop var `i` is unused (`for i in range(n)`); conventional for this codebase (`sim/simulator.gd:264`) — fine as is.
