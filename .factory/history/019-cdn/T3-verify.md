Verdict: PASS

## AC check
- AC3: ✅ `test_gb_served_reported_per_tick` asserts `snap.nodes["cdn"]["gb_served"] ≈ 1000×0.95×80/1e6 = 0.076` (tol 1e-9, hand-computed) plus the $0.08/GB sanity product. Break the formula (drop hit_rate, binary GB, wrong avg_kb) and the assert fails. `test_no_cdn_no_gb_key` guards that base `report()` stays `{}` for non-metered nodes.

## Evidence
- `sim/components/component_sim.gd:56-58`: base `report()` returns `{}` — no-op hook.
- `sim/simulator.gd:143-146`: single call site, right after `sim.warm(in_rate)`. `res` is the same Dictionary object as `snap.nodes[id]` (`snap.nodes[id] = res` at line 121; GDScript Dictionaries are reference types), so `merge` lands in the snapshot. `_backward_pass` only adds keys to the same dicts, so `gb_served` survives. `report()` is called nowhere else (`rg` confirms one call site; not in the backward pass or `to_dict()`).
- `sim/components/cdn.gd:39-41`: `gb_served = throughput × hit_rate × avg_kb / 1e6`, decimal GB, derives only from this tick's throughput — no RNG. `avg_kb` from node config, default 80.0, set in `_init`. `PRICE_PER_GB` defined and unused, per packet.
- Docs updated in the same commit, both lines verbatim from the packet.
- Constraints: economy block (cash), `to_dict()`, `game/` untouched; ~57 changed lines across 5 files, within budget; `test_cdn_billing.gd.uid` committed.
- Tests: `factory test tests/sim/test_cdn_billing.gd` → PASS; `factory gate --item 19 --task 3` → PASS (lint + full suite).

## Findings
None blocking. No debug code, no scope creep.
