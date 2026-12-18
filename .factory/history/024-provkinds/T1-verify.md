Verdict: PASS

## AC check
- AC1: ✅ `test_cache_provision_joins_after_30_ticks` proves both halves:
  tick-0 snapshot `booting == [30]` (fails if boot stays 60+5), op gone and
  `servers == 2` at tick 30 (fails if health_ticks != 0), and the exact
  post-dilution warmth formula `0.5*w29 + 0.001*90*(1-0.125*0.5*w29)`
  (fails if dilution is removed or reordered after warm()).
  `test_new_cache_server_joins_cold` unit-proves the x(n-1)/n dilution
  (0.1 -> 0.05, 1e-9). `test_queue_boots_in_45_ticks` covers queue 45/0.

## Evidence
- `factory test tests/sim/test_provision_types.gd`: PASS.
- `factory gate --item 24 --task 1`: PASS (lint + full suite).
- Fresh run of `test_operations.gd`, `test_blue_green.gd`,
  `test_rolling_deploy.gd`: PASS (app path unchanged; consts kept and
  still consumed by `blue_green.gd:33` / `rolling.gd:8`).
- Docs match behavior: `docs/02` table (30/45/60+5) and the updated
  `docs/03` "New cache" row; `add_server` calls `on_server_joined()` only
  from `ProvisionOperation`, so no unintended dilution path.
- Constraints held: static types, no Node/RNG, guard `model.servers > 1`
  avoids 0/1 dilution; forbidden files (`rolling.gd`, `blue_green.gd`,
  `replica_sim.gd`, `game/`) untouched; `.uid` committed.
  148+/4- across 9 files — within packet scale.

## Findings
- [nit] `sim/components/worker.gd:19`: `WorkerSim.boot_ticks()/health_ticks()`
  overrides have no direct test (packet only specified the queue case).
  Scenario: a later edit flips worker to 30 s and no test fails.
  Fix: extend test 3 with a worker `add_app` snapshot, or accept.

No blocking findings.
