## Goal
Make the `rollback` action end a landed bad release (AC2, docs/02:132): extend it beyond live blue-green ops so rolling back a node applies the inverse of the last release that landed there — μ restored and the error rate cleared this tick.

## Read first (only these; use the line ranges)
- `sim/simulator.gd:84-93`: the current `rollback` kind — live BlueGreenDeploy only, log-only otherwise (the action still lands in `action_log`, so replays stay identical; keep that).
- `sim/simulator.gd:168-171`: `apply_release` — the single choke point every deploy lands through.
- `sim/simulator.gd:60-76`: how deploy actions dispatch.
- `sim/release.gd:35-39`: `undo()` — the inverse release; its `error_rate` defaults to 0.0 and `apply_to` sets `model.error_rate`, so applying an undo restores μ and clears errors (T1 gives this shape).
- `sim/operations/big_bang.gd` (whole): done at `start()` — rollback must work after the deploy Operation is already gone.
- `tests/sim/test_big_bang.gd:1-40`: LEVEL, two-server app graph and deploy test style to copy. Add a `db` sink downstream (`d.add_node("db", "db", {"size": "M"})`, `d.add_edge("app", "db")`) — an App with nothing downstream counts its traffic as errors (project lesson).

## Do
In `sim/simulator.gd` only:
- Add state near the other fields: `var _landed: Dictionary = {}  # node id -> last landed Release (for rollback, docs/02:132)`.
- In `apply_release`, after `release.apply_to(...)`, record `_landed[id] = release`.
- In `_make_operation`'s `rollback` branch: keep the blue-green loop; after `bg.rollback(self)` add `_landed.erase(id)` (bg.rollback lands its undo through `apply_release`, which re-records — erasing after makes a second rollback log-only). Then add the landed-release path:
  `elif _landed.has(id):` → `var rel: Release = _landed[id]`, `apply_release(id, rel.undo())`, `_landed.erase(id)`. Order matters: apply, then erase, so undoing a rolled-back release is never possible.
- No new Operation class: the undo lands this tick, matching the merged blue-green instant switch-back (docs/03:299).
- DECIDED: rollback is an instant inverse, not a strategy-shaped deploy, because the merged sim precedent (docs/03:299) switches back in one tick.

## Verify
- New `tests/sim/test_rollback.gd`, `extends GutTest`. LEVEL as in test_big_bang:1-9 (rate 400, `revenue_per_request: 0.0`, `ticks_per_month: 600.0`); graph client → app `{"size": "S", "count": 2}` → db `{"size": "M"}` (capacity 600 ≫ 400, so no drops; db never sees the errored part). Seed 12345.
- Test 1 `test_rollback_ends_big_bang_errors` (AC2): step; queue big-bang deploy `{"name": "v2.2-bad", "cpu_reduction": 0.3, "error_rate": 0.4}`; step → `app.errored ≈ 160.0`, `app.error_rate ≈ 0.4`. Queue `{"kind": "rollback", "node": "app"}`; step → `app.errored ≈ 0.0`, `app.error_rate ≈ 0.0`, and μ restored: `float(s.nodes["app"]["rho"]) ≈ 400.0 / 600.0`. `sim.action_log.size() == 2`.
- Test 2 `test_rollback_after_rolling_deploy`: queue rolling deploy batch 2 (clamps to the 2-server pool, one 65-tick window): step 67 ticks so the release lands (`app.error_rate ≈ 0.4`); rollback; step → `app.error_rate ≈ 0.0` and `rho ≈ 400.0 / 600.0`.
- Test 3 `test_rollback_is_log_only_when_nothing_landed`: step; rollback; step → `sim.operations.is_empty()`, `sim.action_log.size() == 1`, `app.error_rate ≈ 0.0`; queue and step a second rollback after test-1-style landing is NOT needed — just assert a second immediate rollback stays log-only (`action_log.size() == 2`, everything else unchanged).
- `factory test tests/sim/test_rollback.gd` must pass, then the full gate (`factory gate`).

## Constraints
- Expected size: ~10 changed lines in `sim/simulator.gd` + ~60 test lines. Much bigger → stop and report.
- Don't touch: `sim/release.gd` (undo already inverts error_rate after T1), `sim/operations/*`, `sim/snapshot.gd`, `game/`, docs (docs/02:132 + docs/03:299 already cover this).

## Out of scope
- Cancelling an *in-flight* rolling deploy (its release has not landed, so there are no errors to end; live cancel is a separate concern).
- Rollback performed as a strategy-shaped deploy over time (DECIDED above).
- Canary halting — `halt_deploy` already exists.
- UI buttons for rollback.
