Verdict: PASS

## AC check
- AC1: ✅ test_bad_release_big_bang: big-bang deploy of error_rate 0.4 at rate 100 gives app errored == 40.0, app error_rate == 0.4, snap.error_rate == 0.4, and edge app>db == 72.0 (surviving 60 × amp 1.2) — errors consume capacity but never go downstream. test_clean_release_errors_nothing proves the 0.0 default and snapshot fields. Falsifiable: dropping `model.error_rate = error_rate` (release.gd:39) → errored 0.0 fails; dropping `served -= errored` (node_model.gd:66) → edge 120.0 fails.

## Evidence
- `factory test tests/sim/test_bad_release.gd`: PASS. `factory gate --item 28 --task 1`: PASS (lint, test).
- Diff scope matches packet: 15 sim lines across the 3 named files + 46 test lines; no untouched-file violations (operations/*, snapshot.gd, events.gd, game/ untouched); no RNG, no debug code, static types used.
- undo() (release.gd:44) builds a Release without error_rate → apply_to sets 0.0, clearing the rate; blue_green.gd:65 rollback path inherits this correctly.
- The `capacity <= 0` early-return "errored": 0.0 key is exercised by the full suite (test_events.gd crash events), so the new `float(res["errored"])` at simulator.gd:264 cannot crash on a crashed node.

## Findings
- [nit] Packet Verify said assert edges["app>db"] ≈ 60.0; the test asserts 72.0. The test is right: AppSim applies amp = 0.9 + 3×0.1 = 1.2 to the app→db edge (app_sim.gd:17,27; simulator.gd:283-286), so 60 surviving requests send 72 units. The packet's number forgot the documented amplification. No code change needed; worth fixing the packet text so future readers don't "correct" the test to a wrong value.
