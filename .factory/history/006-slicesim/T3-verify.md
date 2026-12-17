Verdict: PASS

## AC check
- AC3: ✅ `test_replayed_action_log_is_identical` (tests/sim/test_simulator.gd:158) runs 70 ticks with actions at ticks 0 and 5, records `action_log`, then re-simulates from a fresh `Simulator.new(design, level, 12345)` feeding the log at its recorded ticks and asserts `JSON.stringify(step().to_dict())` is byte-identical for every tick, plus log contents/ticks (`log[0][0]==0`, `log[1][0]==5`) and `sim2.action_log == log`. Any wrong apply-tick, boot-timing, or hidden state divergence fails it. No global randomness exists in `sim/` (only `_rng` seeded from `rng_seed`, simulator.gd:15,26).
- Packet extras verified: `queue_action` applies at start of next `step()` and logs `[tick, action]` (simulator.gd:42-53); server joins after 60 ticks with hand-computed backlog/rho (`test_new_app_serves_after_60_ticks`: 6000 at tick 59, 5800 & rho 400/600 at tick 60 — matches NodeModel.step math); cost starts immediately (`test_booting_app_costs_money`: burn 100/600 from tick 0); `booting: [ticks_left,...]` in node snapshot (simulator.gd:92).
- `factory test tests/sim/test_simulator.gd`: PASS. `factory gate --item 6 --task 3`: PASS (lint, test).

## Findings
- [nit] `sim/simulator.gd:45-52`: `add_app` accepts any existing node id; `{"kind":"add_app","node":"db"}` would add a DB server (+$300/mo, 60-tick boot). Deterministic and replay-safe, but an invalid action is silently accepted instead of skipped. Scenario: UI sends add_app on a db node → server count rises. Fix: guard `str(n["type"]) == "app"`.
- [nit] `sim/simulator.gd:43,60`: untyped loop vars (`for action in _pending`, `for b in _boots`) vs CLAUDE.md "use static types everywhere"; consistent with pre-existing loops in the same file, so minor.

No scope creep: only the two named files touched; no milestone-2 operations added.
