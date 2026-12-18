Verdict: PASS

## AC check
- AC1: ✅ `test_rolling_config_deploy_lands_at_end` proves "rolls over, not at once": at tick 1 (op live, first batch drained) app rho ≈ 400/300 (one-server dip) and edges still show `app>db` present / `app>cache` absent; ticks 2–65 keep the dip and the old graph; tick 66 (batch swap) still mid-roll, changes NOT landed; tick 131 (last batch back) op gone, phase `in_rotation`, edges rewired (`app>cache`, `cache>db` in, `app>db` out), `CacheSim.pattern == "read-through"`, rho back to 400/600. `test_big_bang_config_deploy_instant` proves the at-once counterpart. Non-tautological: an at-once implementation fails the tick-1 edge/rho asserts; a never-landing one fails tick 131; no-dip fails rho.

## Verification run
- `factory test tests/sim/test_config_deploy.gd`: PASS
- `factory gate --item 29 --task 3` (lint + test): PASS
- Rolling line-for-line parity with `RollingDeploy` confirmed (`sim/operations/config_deploy.gd:36-59` vs `sim/operations/rolling.gd:26-52`); only the `_land` step differs, using atomic `apply_config_changes` (`sim/simulator.gd:252-272`) with the failed-race path per packet. Dispatch matches spec (`sim/simulator.gd:135-140`); only rolling/big_bang reachable — queue validator refuses others (`sim/simulator.gd:61-63`). `.uid` files committed; worktree clean; no debug code; untouched-files constraint respected.

## Findings
- [nit] `sim/simulator.gd:300-308`: the rolling `_land` mutates the design inside `_advance_operations`, after this tick's `_design.version != _order_version` re-check, so the landing tick's snapshot is computed with the previous topological order (every prior graph mutation — big-bang config, remove — lands in `start()`, before the check). Scenario: at tick 131 the snapshot edges show `cache>db`, but if the stale order processes db before cache, db's per-node numbers that tick miss cache's forwarded load; self-corrects at tick 132 and replays stay deterministic, so cosmetic only. Fix: re-run the order check after `_advance_operations`, or note the one-tick lag in the doc/op comment.
