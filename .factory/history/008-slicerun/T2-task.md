## Goal
Traffic is visible as dots flowing along wires.
## Read first
- `docs/04-tech-stack.md:157-162`
- `game/run/run_view.gd`
## Do
- `game/run/dot_layer.gd`: `class_name DotLayer extends MultiMeshInstance2D`, `MAX_DOTS := 3000`.
- `set_edges(edges: Array)`: each is `{from: Vector2, to: Vector2, rate: float}`. Dots per edge are proportional to rate, and everything scales down together when over the cap. An edge with traffic gets at least one dot.
- Allocate `instance_count` once and set `visible_instance_count`. Move dots in `_process` by a phase per dot. Never create a node per dot.
- RunView feeds it positions from the graph and rates from each snapshot.
## Verify
Add `tests/game/test_dot_layer.gd`: `test_density_follows_rate` (double the rate gives double the dots), `test_dots_never_exceed_cap`.
## Constraints
- ~80 lines. Any randomness here is visual only, never from the sim's RNG.
