## Goal
Tell players how to use the canvas with a small list that is always visible in build mode.

## Read first (only these; use the line ranges)
- `game/build/build_view.gd:21-44`: `_ready`, which builds the palette buttons and the status label
- `game/build/build_view.tscn:22-24`: the palette is a 140 px wide VBoxContainer
- `tests/game/test_build_view.gd:1-24`: helpers and test style (`_view()` instantiates the scene)

## Do
- Add a constant `CONTROLS_HELP: String` with these lines, separated by blank lines:
  - `Move canvas: hold Space and drag, or middle-drag`
  - `Zoom: scroll`
  - `Move component: drag its title`
  - `Connect: drag from a right dot to a left dot`
  - `Disconnect: drag the wire off the left dot`
  - `Delete: select, then press Delete`
- In `_ready`, after the palette-button loop (line 29), add a `Label` named `Help` to the palette with that text. Set `autowrap_mode` to `TextServer.AUTOWRAP_WORD_SMART`, font size 12, and a slightly dimmed `modulate`.

## Verify
- Add test `test_controls_help_is_visible` in `tests/game/test_build_view.gd`: `Layout/Palette/Help` exists, is visible in the tree, and its text contains "Move canvas", "Zoom", "Move component", "Connect", "Disconnect" and "Delete". After 2 frames the palette is still 140 px wide.
- `factory test tests/game/test_build_view.gd` must pass, then the full gate

## Constraints
- Expected size: ~40 changed lines across 2 files. If it's much bigger, stop and report.
- Use static types everywhere.
- Don't touch: `sim/`, `addons/`, `game/run/`
