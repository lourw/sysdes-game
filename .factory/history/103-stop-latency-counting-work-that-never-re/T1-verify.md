Verdict: PASS

## AC check
- AC1: ✅ `test_cdn_hits_skip_the_origin` in `tests/sim/test_backward_pass.gd:61` is a genuine regression test. Old code divided `w_resp` by `wsum` (= edge cdn>app = 5), giving client = cdn_lat + app_resp; new code divides by `maxf(wsum, throughput)` (= 100), giving cdn_lat + 0.05*app_resp. Since app_resp > 0 (service time = 1/mu > 0 in `sim/node_model.gd:72`), the assertion `client == cdn_lat + 0.05*app_resp ± 0.0001` strictly fails pre-fix and passes post-fix. `factory test tests/sim/test_backward_pass.gd` → PASS; `factory gate --item 103 --task 1` → PASS (lint + full suite).

## Findings (FAIL only if at least one is blocking)
- None blocking. Verified against packet:
  - Formula matches spec exactly (`sim/simulator.gd:667-668`): `maxf(wsum, throughput)`, 0.0 when denom is 0 (both-zero case covered by `if denom > 0.0 else 0.0`).
  - Doc sentence added to `docs/03-simulation-model.md` §2 backward-pass paragraph: absorbed requests count as zero downstream time. ✅
  - `sim/tracers.gd` untouched; diff is ~5 changed lines + 21 test lines + 1 doc line, within "~6 changed lines plus tests". No scope creep.
  - Existing chain/weighted-average tests untouched and green: for App, DB-unit edges (1.2 units/req → wsum 360 > throughput 300, or 6 > 5 in the CDN test) keep wsum as the winner, so those expectations are unchanged.
  - Non-tautological: the 0.05 factor is hardcoded from CdnSim's fixed miss_fraction (`sim/components/cdn.gd:32`), an independent fact, not read from the snapshot.
- [nit] `tests/sim/test_backward_pass.gd:78` reads `app_resp` from the same snapshot, so the test is insensitive to a regression inside the App's own response time; acceptable here since those numbers are pinned by test_simulator.gd (file header says so) and AC1 only concerns the CDN weighting.
