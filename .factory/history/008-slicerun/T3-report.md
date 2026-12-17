Status: done
Gate: PASS (lint, test)
## Changed
- `game/run/health.gd` (+`.uid`): new `Health` — static `state(rho, healthy)`: `ok` below 0.7, `warn` below 0.95, else `bad`; `healthy == false` is always `bad`. Owns the shared `COLORS` and `ICONS` (✓ / ⚠ / ✕) so color is never the only signal.
- `game/build/component_node.gd`: `show_metrics(metrics)` — tints `self_modulate` by `Health.state` and shows `"✓ 62% q0"` (icon, utilization percent, backlog) in a lazily created `Metrics` label.
- `game/run/hud.gd` (+`.uid`) and `game/run/hud.tscn`: new `RunHud extends Label`; `show_snapshot(snap, length)` renders cash, p99 converted seconds→ms, error rate %, and tick/length (tick shown 1-based).
- `game/run/run_view.gd`, `run_view.tscn`: added a `Nodes` Control overlay and a `Hud` instance; `start()` spawns one `ComponentNode` per design node at its design position (design is fixed per run, so once at start); every snapshot tints the nodes via `show_metrics` and refreshes the HUD.
- `tests/game/test_hud.gd` (+`.uid`): new tests.
## Tests
- `test_health_thresholds` in `tests/game/test_hud.gd`: proves the 0.7 / 0.95 boundaries (0.69 ok, 0.7 warn, 0.94 warn, 0.95 bad) and that unhealthy forces `bad`.
- `test_hud_shows_cash_and_p99` in `tests/game/test_hud.gd`: proves hud.tscn instantiates and the text carries cash 1234, p99 250 ms (from 0.25 s), error 2.0%, tick 5/10.
- `test_show_metrics_tints_by_state` in `tests/game/test_hud.gd`: proves node tint follows utilization (0.97 → bad color + ✕ + "97", 0.3 → ok color + ✓) — the AC3 color link.
- Focused run PASS; full gate PASS (lint, test).
## Follow-ups
- The run view currently has no edges drawn (only dots); a visible wire layer between nodes is not in this packet.
- `healthy` is hardcoded `true` by the simulator today, so the `not healthy → bad` branch is unit-tested only; it lights up when the sim starts reporting unhealthy nodes.
