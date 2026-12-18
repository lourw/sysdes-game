Verdict: PASS

## AC check
- AC1: ✅ `test_rolling_deploy_batch_1` proves both halves.
  - "Exactly one batch at a time": on a 2-server pool (μ 300 each) rho ≈ 400/300 is
    asserted every tick 1..130 (independently re-derived from app_sim.gd's μ/cost
    tables and ProvisionOperation.TOTAL_TICKS = 65). Two batches out → capacity 0;
    a gap between batches → rho 400/600; either breaks a per-tick assert. The tick-66
    `booting == [65]` assert proves the swap is same-tick (next batch out the tick
    the previous returns), matching docs/03:298.
  - "Adds no cost": `s.cash == 1000.0 - 132.0 * 100.0 / 600.0` (= 978) is exactly
    the baseline $100/month burn (2 × S @ $50, ticks_per_month 600); any charge in
    the op, or move_servers touching _monthly, breaks it. Confirmed rolling.gd has
    no charge_running call and extra_cost_per_tick stays 0.0 (simulator.gd:282-285),
    and move_servers (simulator.gd:121-127) never touches the bill — docs/02:128
    lists Rolling cost as "None".
  - Not tautological; focused test and full gate (`lint`, `test`) both pass.

## Findings
- [nit] `sim/operations/rolling.gd:49`: `progress` stays 0.0 through the entire first
  batch (only updated after a swap sets it to `_returned/_total_batches`), so a future
  UI progress bar shows nothing for half a 2-batch roll. Packet-specified code; no AC
  impact.

Scope: commit is exactly the packet (55+16+51 lines + the required .uid files); no
UI/level/snapshot creep; sim/ stays pure (lint passes), static-typed, no RNG, no
debug leftovers. Doc citations verified: docs/03:298 and docs/02:128 say what the
class comment claims.
