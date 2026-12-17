Verdict: PASS

## AC check
- AC2: ✅ `test_cache_aside_split_and_warming` proves the App sends misses to the DB itself
  (tick 1 cold: app>db = 240*(0.3+0.9*1.0) = 288, db rho = 288/1200; tick 2 at hit 0.125:
  app>db = 261, app>cache stays 216, warmth capped 1.0). `test_cache_aside_falls_back_when_down`
  proves DB fallback while down (app>cache == 0.0, app>db == 288.0, error_rate == 0.0).
  Mutation-check: dropping the outbound_shares override gives 144/144 (fails); dropping warm()
  leaves tick-2 db at 288 (fails); dropping the crash bypass gives app>cache = 216 (fails).

## Evidence
- `factory test tests/sim/test_cache.gd` PASS; `factory test tests/sim/test_simulator.gd` PASS
  (legacy amp `app>db == 360` intact); `factory gate --item 16 --task 2` PASS (lint + test).
- Hand-checks match: shares computed at sim/simulator.gd:115 before sim.warm at :127; base
  virtuals (component_sim.gd:42-47) return {} -> legacy branch, non-cache nodes untouched.
  Crash path: CacheSim.crash() zeroes warmth so miss_fraction()=1.0 -> units=1.2 -> 288;
  out[cache]=0.0 makes `== 0.0` exact-equality safe. Backward pass weights a 0.0 edge as 0,
  so reads correctly see DB latency while down. Diff touches only the 3 packet files + test;
  router.gd/registry.gd/cache_sim.gd/game/ untouched; sim/ stays RefCounted, static types used.

## Findings
- [nit] sim/simulator.gd:121-124: default-path rate is now T*(m/n) instead of the old
  (T/n)*m, which can differ by 1 ulp (e.g. T=100, n=3), technically against the "bit-for-bit"
  constraint. Scenario: only matters if anything ever byte-diffs snapshots across versions;
  all tests use 1e-4 tolerance and this is exactly the formula the packet's Do section
  prescribed. Fix (optional): hoist `var split := float(res["throughput"]) / downs.size()`
  and multiply, or relax the constraint wording.
- [nit] tests/sim/test_cache.gd:102-112: the packet's prose promises "reads correctly see DB
  latency" while down, but no assertion pins it (structurally true via _backward_pass
  weighting, simulator.gd:156-163). Add a response_time assertion in T3 if it matters.
