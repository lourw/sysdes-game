Verdict: PASS

## AC check
- AC2: ✅ `test_static_requests_cause_no_db_work` (tests/sim/test_app_static.gd:42): full Simulator run, CDN topology (app receives 75 api + 1.25 static misses, `app>db` == 75.0) and no-CDN topology (receives 100, `app>db` == 75.0). Hand-computed, not tautological. Fails if either half breaks: dropping the `api` factor in app_sim.gd:88 gives 76.25 ≠ 75; reverting request_mix's static-exclusion gives 56.25 ≠ 75 in both topologies. Capacity half of AC2 remains covered by the pre-existing `test_static_loads_app_capacity` (rho == 400/300).

## Packet compliance
- per_request/needing exclude static-only endpoints and renormalize over remaining shares; static-only levels return all zeros (sim/request_mix.gd:16-18, 43-45). Only caller is AppSim (verified by rg), so no fallout elsewhere.
- AppSim multiplies read (via store_reads, cache path included), write and job shares, and the unserved fraction, by `1.0 - static_fraction` (app_sim.gd:84, 88, 105, 109, 149). `static_fraction` is the node's incoming static share set per tick at simulator.gd:519, so no double-scaling — 76.25 × (1 − 1.25/76.25) = exactly 75.
- Constraint honored: commit touches only app_sim.gd, request_mix.gd, test_app_static.gd; simulator.gd untouched.
- `factory test tests/sim/test_app_static.gd` PASS; `factory gate --item 106 --task 3` PASS (lint, test).

## Findings
- [nit] `sim/components/app_sim.gd:105`: the write/job scaling shares the `api` factor but the new test's level has no write/job endpoints, so deleting `* api` on the write or job line passes every current assertion. Scenario: regression on the write path ships unnoticed. Fix: extend the test level with a write endpoint and assert `app>db` read+write total, or add a job-endpoint case.
- [nit] `tests/sim/test_request_mix.gd`: no direct unit test of the new static-only branches (`per_request` all-zeros at request_mix.gd:17, `needing` 0.0 at :44); CLAUDE.md asks for a hand-computed test per new sim behavior. Fix: add a static-only-endpoints case asserting zeros.
