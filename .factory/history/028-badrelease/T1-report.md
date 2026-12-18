Status: done
Gate: PASS (lint, test)
## Changed
- `sim/release.gd`: added `error_rate: float = 0.0` field + third `_init` param; `from_dict` reads `d.get("error_rate", 0.0)`; `apply_to` sets `model.error_rate = error_rate` (set, not blend — undo's Release defaults to 0.0 so applying it clears the rate). `undo()` untouched.
- `sim/node_model.gd`: added `error_rate: float = 0.0` next to `capacity_scale`; `step()` now computes `served = minf(rate + drained_rate, capacity)`, splits off `errored = served * error_rate`, returns the reduced `served` under `"throughput"` plus `"errored"`; added `"errored": 0.0` to the `capacity <= 0` early-return dict.
- `sim/simulator.gd`: forward loop counts `errors += float(res["dropped"]) + float(res["errored"])`; `_backward_pass` `own_errors = float(node["dropped"]) + float(node["errored"])`.
- `tests/sim/test_bad_release.gd` (new, + `.uid`): AC1 tests per packet.
## Tests
- `test_clean_release_errors_nothing`: default 0.0 → `errored == 0.0`, `error_rate == 0.0` in the snapshot.
- `test_bad_release_big_bang`: 40% bad release via big-bang deploy → app `errored ≈ 40`, node `error_rate ≈ 0.4`, `s.error_rate ≈ 0.4` (40/100 emitted), and the app>db edge carries only the survivors. Failed first (no `errored` key), then passed.
## Follow-ups
- Packet's hand-computed `edges["app>db"] ≈ 60.0` missed the pre-existing app→db read/write amp (`read_share + 3×(1−read_share)` = 1.2 at read_share 0.9, `sim/components/app_sim.gd`); the correct value is 60 × 1.2 = **72.0**. Test asserts 72.0 with a comment — intent preserved (errors never reach the db: 72, not 120). Behavior is correct; only the packet arithmetic was off.
- Docs unchanged: docs/03:301 already specifies this behavior.
- Canary-stage blending (T4), rollback (T2), patch deadlines (T3) untouched, per scope.
