## Goal
The player can see which node is hot, and how money and latency are doing.
## Read first
- `game/run/run_view.gd`
- `game/build/component_node.gd`
- `sim/snapshot.gd`
## Do
- `game/run/health.gd`: static `state(rho: float, healthy: bool) -> String`: `ok` below 0.7, `warn` below 0.95, else `bad`.
- `ComponentNode.show_metrics(metrics)`: tint by state, and show the utilization percent and backlog as text.
- `game/run/hud.gd` and `.tscn`: cash, p99 in ms, error rate, tick / length.
## Verify
Add `tests/game/test_hud.gd`: `test_health_thresholds`, `test_hud_shows_cash_and_p99`.
## Constraints
- ~80 lines across 5 files. Pair each color with a ✓ / ⚠ / ✕ icon.
