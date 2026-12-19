Verdict: PASS

## AC check
- AC1: ✅ test_writes_without_a_db_are_errors + test_jobs_without_a_queue_are_errors (tests/sim/test_backward_pass.gd) drive the full Simulator and assert App error_rate, propagation to client, and run error_rate. Pre-fix these fail: outbound_shares already class-routed (writes silently dropped, error_rate 0.0 ≠ 0.1). test_request_mix.gd pins needing() with hand-computed numbers incl. unnormalized shares and zero-sum fallback. Not tautological.

## Evidence
- factory gate --item 105 --task 1: PASS (lint, test).
- Fresh re-runs of the 7 suites most exposed to the behavior change (app→replica/cache/queue graphs): all PASS.
- unserved_fraction mirrors outbound_shares' even-split condition exactly (early 0.0 on read-through cache or non-class relay). ReplicaSim extends DbSim (replica_sim.gd:2) but the elif checks ReplicaSim first (app_sim.gd:121), so replicas correctly don't accept writes — same order as outbound_shares.
- No double counting: res["unserved"] added once to run errors (simulator.gd:523) and once to own_errors in _backward_pass (simulator.gd:678); no-wire path untouched. Deterministic (no RNG), sim/ pure, game/ untouched. docs/03:119 already mandates this behavior, so no doc change owed.

## Findings
- [nit] sim/components/app_sim.gd:118-120: a crashed cache-aside as the App's only downstream — read_target stays true so reads aren't counted unserved, yet outbound_shares gives the crashed cache 0.0 and there are no stores to carry the miss fraction, so reads vanish error-free. Pre-existing "bypass, no errors" behavior and consistent with the packet's "no target among downs" wording; flagging only as a known gap.
- [nit] 82 sim lines vs the packet's ~45; the overage is doc comments, no scope creep beyond the Do items.
