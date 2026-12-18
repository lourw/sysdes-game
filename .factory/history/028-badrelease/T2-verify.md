Verdict: PASS

## AC check
- AC2: ✅ `test_rollback_ends_big_bang_errors`: big-bang `v2.2-bad` → errored ≈ 160.0 (400×0.4), error_rate ≈ 0.4; after rollback step → errored ≈ 0.0, error_rate ≈ 0.0, μ restored (rho ≈ 400/600), action_log == 2. Deleting the landed-release path in `_make_operation` fails this test directly (errored stays 160). `test_rollback_after_rolling_deploy` proves the rolling path lands through the same `apply_release` choke point and rolls back. `test_rollback_is_log_only_when_nothing_landed` proves the null-op stays log-only twice over. Fix-1's `test_rollback_after_remove_is_log_only` proves the crash regression: without `_landed.erase(id)` in `remove_node_now` (simulator.gd:144), rollback after remove hits `_sims[id]` in `apply_release` → KeyError.

## Evidence
- `factory test tests/sim/test_rollback.gd` → PASS (4s). `factory gate --item 28 --task 2` → PASS (lint, test).
- `Release.undo()` is an exact multiplicative inverse (release.gd:41-46) and its error_rate defaults to 0.0, so `apply_to` clears the rate (docs/03:301 "Set, not blend"). Hand-computed asserts, no tautologies.
- `_landed` records only at full landing: rolling.gd:43 and canary.gd:42 call `apply_release` only on completion (canary blends via `set_mu_value`, not recorded); replay re-derives `_landed` from action_log — deterministic, no snapshot/save bypass found.
- Updated `test_blue_green.gd` (rollback-after-retire now undoes the landed release): legitimate — the packet's goal explicitly extends rollback beyond live blue-green ops per docs/02:132; the old expectation contradicted AC2 and the cost assertion (100/600) is preserved.

## Findings
- [nit] `sim/simulator.gd:96`: `_landed.erase(id)` runs unconditionally after `bg.rollback(self)`, but `blue_green.gd:62` only re-records via `apply_release` when `phase == "switched"`. Scenario: big-bang R1 lands, then a blue-green deploy is rolled back during boot → R1's record is dropped and a later rollback is log-only though R1 is still applied. Faithful to the packet's literal instruction, corner-case semantics only; consider erasing only when the undo actually landed.
- [nit] Rollback during an in-flight canary applies the prior release's undo over the blended μ; the canary's `_mu_old` restore at 100% then silently re-applies it. Undefined corner (in-flight cancel is out of scope; `halt_deploy` exists); no persisting wrong state.

Scope: simulator.gd ~17 lines + 96 test lines vs packet's ~10/~60 — includes the fix-1 regression test, not "much bigger". No debug code, no new Operation class, untouched-files constraint respected (test_blue_green.gd was not on it).
