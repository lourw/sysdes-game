Verdict: PASS

## AC check
- AC3: ✅ test_missed_deadline_fires_incident_once proves the miss half: no tagged
  release → tick 4 incidents empty, tick 5 exactly one record {name "cve-http",
  tick 5, penalty 100.0}, cash delta 4→5 == delta 5→6 minus 100 (hand-computed,
  non-tautological), tick 6 silent (fired once). test_patch_on_deadline_tick_does_not_fire
  proves the met half: tagged big-bang lands tick 4, deadline 5 → incidents empty
  across all 9 snapshots and two post-land cash deltas equal (no hidden penalty).
  Both tests fail if the behavior breaks (done-marking, once-only firing, or the
  penalty accounting).

## Verification run
- factory test tests/sim/test_patch_deadline.gd → PASS
- factory gate --item 28 --task 3 → PASS (lint, test)

## Review notes (no blocking issues)
- Ordering guarantee holds in code: _apply_actions() at simulator.gd:229 runs
  BigBangDeploy.start() → apply_release before the end-of-step patch check
  (simulator.gd:371-377), and _advance_operations (rolling/canary/blue_green
  landings) also precede it — matches the doc's inclusive-deadline claim.
- Malformed-entry leniency in _init mirrors sim/events.gd:18-31 exactly.
- Snapshot.incidents is a per-instance default (fresh Array per step) and is in
  to_dict(); no RNG; sim/ stays pure; forbidden files untouched; diff size in
  packet budget; no debug leftovers.

## Findings
- [nit] tests/sim/test_patch_deadline.gd:44: name claims "on_deadline_tick" but
  the deploy lands tick 4 (queued after 4 steps, applied at step head for tick 4),
  one tick before deadline 5. Scenario: moving the patch check above
  _apply_actions/_advance_operations would violate the documented inclusive
  boundary yet pass every test. Fix: queue after 5 steps instead of 4, or rename.

VERDICT: PASS
TASK: T3
BLOCKING: 0
TOP: test name overstates coverage — inclusive on-deadline landing is correct in code but untested (nit)
