Status: done
Gate: PASS (lint, test)
## Changed
- `sim/simulator.gd`: `remove_node_now` now erases `_landed[id]` alongside `_prev_resp.erase(id)` — fixes the [blocking] remove-then-rollback crash (stale landed entry sent `apply_release` into `_sims[id].model` on a missing key, "Invalid access to property or key 'app'" at simulator.gd:183). Invariant restored: `_landed` keys ⊆ `_sims` keys, since only `apply_release` records.
- `tests/sim/test_rollback.gd`: added `test_rollback_after_remove_is_log_only` (crash regression for the finding).
## Tests
- `test_rollback_after_remove_is_log_only` in `tests/sim/test_rollback.gd`: big-bang lands v2.2-bad (errored 160), remove app, rollback → step completes, log-only (`action_log.size() == 3`, no operations, app still gone). Fails on the pre-fix code with the exact engine error from the finding; passes after the one-line fix.
- The three existing rollback tests still pass; full gate (lint + all GUT tests) PASS.
## Follow-ups
- [nit from review, not changed] `_landed.erase(id)` after `bg.rollback(self)` also runs when the blue-green was still booting (no undo applied, nothing re-recorded), so a booting cancel forfeits an earlier landed release's rollback. Kept as-is because the packet dictates the unconditional erase; whether booting-cancel should preserve the earlier undo is an owner decision.
- No other files touched; docs/02:132 already covers landed-release rollback.
