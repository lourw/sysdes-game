## Repro
1. Wire client -> app -> db and click Launch.
2. Wait for the run to end (pass or fail).
3. Click Retry on the result panel.

## Expected
Build mode returns with the same components, wires, positions and build-mode server counts, ready to edit or launch again.

## Actual
The canvas is empty. Within 0.5 s autosave also overwrites the saved design with the empty one, so a page refresh cannot bring it back.

## Suspected area
- `game/main.gd:108-111`: `_on_retry_pressed` calls `_build.reset_canvas()`
- `game/build/build_view.gd:133-141`: `reset_canvas` clears the Design and frees every node
- `docs/02-core-loop.md:40-42`: the old rule, "full restart ... with an empty canvas"

## Acceptance criteria
- **AC1**: a regression test reproduces the bug and passes after the fix: a real click on Retry after a finished run leaves the design's nodes, wires, positions and counts unchanged, and Launch is enabled
- **AC2**: after Retry no node shows run metrics or a health tint, and an app node shows its build-mode server count, not the run's live count

## Out of scope
- A "Start over" or clear-canvas button
- Level select, the brief screen and the debrief

## Assumptions
- Owner decision (2026-12-18): Retry always keeps the design, after a pass or a fail. This replaces the empty-canvas rule in docs/02.
- Servers added live with "+ server" belong to the run and are not kept.
- Nodes the player moved during the run stay where they were moved.
