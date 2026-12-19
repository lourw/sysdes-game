# sysdes-game

A browser game about designing systems and running them under load. Godot 4, GDScript.

## Source of truth

`docs/` holds every design decision. Start with `docs/README.md`. If behavior has to differ from the docs, change the doc in the same commit.

- `docs/03-simulation-model.md`: how the simulation works
- `docs/05-mvp-scope.md`: milestones and scope. Anything outside its "In scope" table needs an owner decision.

## Commands

| Command | What it does |
|---|---|
| `make setup` | Imports assets. Run it once in a fresh checkout. |
| `make test` | Runs all GUT tests headless |
| `make test-file FILE=tests/sim/test_x.gd` | Runs one test file |
| `make lint` | Checks that `sim/` is pure |
| `make web`, then `make serve` | Builds the web version and serves it on http://localhost:8060 |
| `make test-web` | Builds the web version and plays one full loop in headless Chromium (Playwright) |
| `make test-runner test-lint` | Checks the scripts themselves. Run after editing `scripts/`. |

## Layout

- `sim/`: simulation logic
- `game/`: scenes and UI
- `data/`: levels and calibration numbers
- `tests/`: GUT tests, named `test_<subject>.gd`
- `addons/gut/`: vendored, don't edit

## Rules

- **`sim/` is pure.** Use `RefCounted` classes only, never `Node`, `SceneTree`, `get_tree` or anything in `game/`.
- **The sim is deterministic.** All randomness comes from a generator seeded by the run's seed, never from global `randf()` or `randi()`.
- **Use static types everywhere**, e.g. `var rate: float`.
- **Every new sim behavior has a test** with hand-computed numbers.
- **Every new player action has a real-input test** that performs it through `tests/helpers/player_input.gd` and checks the result. Emitting the signal by hand doesn't count.
- **Levels are data.** A new level should not need new code.
- **Never create one node per traffic dot.** Use one `MultiMeshInstance2D`.
- `make test` and `make lint` must pass before a commit.
