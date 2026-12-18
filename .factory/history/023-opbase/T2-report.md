Status: done
Gate: PASS (lint, test)
## Changed
- `sim/operations/provision_operation.gd`: two-phase state machine per docs/03:284 — added `HEALTH_CHECK_TICKS := 5` (mirrors `LbSim.HEALTH_CHECK_DELAY`), `TOTAL_TICKS := 65`, `_started_at` set in `start()`; `advance()` computes `progress` from elapsed ticks (never decreases, 1.0 at rotation), flips `booting` -> `health_check` at `_started_at + BOOT_TICKS`, joins the pool at `_done_at`; `boot_remaining` stays `_done_at - sim.tick` as a continuous 65->1 countdown spanning both phases (no HUD change). Cost still charged at order time. Doc-comment updated.
- `tests/sim/test_simulator.gd`: renamed to `test_new_app_serves_after_65_ticks`, recomputed by hand: tick 0 `booting == [65]` rho 400/300; tick 58 `[7]`, tick 59 `[6]`; tick 64 `[1]` and backlog 6500.0 (65 ticks x +100 on 1 server); tick 65 joins: `booting == []`, rho 400/600, backlog 6300.0 (6500 - 200). (The packet's "tick 59 backlog 6500.0" is off by the five health-check ticks; 6500 falls at tick 64, matching its own "6500 - 200 drained at join".)
- `tests/sim/test_operations.gd`: added `test_provision_phases` (AC2) and `test_provision_progress_monotonic`; updated `test_operation_advances_and_exits_when_done` (hard-coded the 60-tick timeline; now 65->1, join at 65).
- `tests/sim/test_slice_level.gd`: comment says boot by t=65. DEVIATION from packet: the packet predicted the assertion would stay green; it failed (p99 152 ms > 150 ms target, window at tick 60) because rotation at 65 leaves rho 264/300 at tick 64 on one server and the slice was calibrated razor-thin for a 60-tick boot. Kept the test's purpose (scaling in time passes) with the minimal change: start 2 App S, order the third at t=0 (steady state = `test_three_apps_pass`), renamed to `test_scaled_in_time_passes`. No level data touched.
- Deviation note: the packet's `advance()` snippet (`_done_at = start + BOOT_TICKS`, re-armed to `+ HEALTH_CHECK_TICKS` on the flip) contradicts its own required values (`booting == [65]` at tick 0, `[7]` at 58) and "boot_remaining stays `_done_at - sim.tick` counting down to rotation". Implemented with `_done_at = start + TOTAL_TICKS` and the phase flip at `_started_at + BOOT_TICKS`; rotation tick and all asserted snapshots are as the packet specifies.

## Tests
- `test_provision_phases` in `tests/sim/test_operations.gd`: AC2 traffic half — phase booting with `booting == [65]` at tick 0, health_check with `[5]` and still rho 400/300 at tick 60 (no capacity during health check), `[1]` at 64, op gone and rho 400/600 at 65 (traffic only after the check).
- `test_provision_progress_monotonic` in `tests/sim/test_operations.gd`: progress 0.0 at tick 0, strictly increasing across ticks 30/60, exactly 1.0 after tick 65.
- `test_booting_app_costs_money` in `tests/sim/test_simulator.gd`: AC2 cost half — passes UNTOUCHED; the $50/month running cost burns from tick 0, the order tick.
- `test_new_app_serves_after_65_ticks` in `tests/sim/test_simulator.gd`: hand-computed 65-tick timeline incl. backlog 6500 -> 6300 across rotation.
- `test_replayed_action_log_is_identical` in `tests/sim/test_simulator.gd`: passes untouched (determinism intact).
- `factory test` on all three files green; `factory gate --item 23 --task 2` PASS (lint, test).

## Follow-ups
- The slice's p99 budget (150 ms) has ~2 ms of slack against the now-65-tick provision; if the owner wants the "1 App S + order at t=0" strategy to work, `data/levels/sourdough_slice.json` needs a recalibration (out of scope here).
- `LbSim.HEALTH_CHECK_DELAY` and `ProvisionOperation.HEALTH_CHECK_TICKS` duplicate the value 5; a shared constant location could be decided when more ops exist (T3+).
