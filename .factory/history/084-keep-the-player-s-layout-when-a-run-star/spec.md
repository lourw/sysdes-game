## Repro
1. In the build view, add a db and drag it somewhere else by its title bar.
2. Wire client to db and press Launch.

## Expected
The run view shows the components laid out the way the player arranged them.

## Actual
The run view puts components back where they were first created. Measured headless: after dragging db_1 to (500, 400), `design.nodes["db_1"]["position"]` is still [60, 140], and the run view draws it there.

## Suspected area
- `game/build/build_view.gd:47-60`: `add_component` stores the first position; nothing updates it after a drag
- `game/run/run_view.gd:67-101`: nodes and dots are both placed from the design's positions

## Acceptance criteria
- **AC1**: a regression test reproduces the bug and passes after the fix: after a component moves on the canvas, its position in the design matches its `position_offset`

## Out of scope
- Scaling or shifting the layout to fit the run view: item 089 runs on the build canvas instead
- Pan and zoom in the run view
- Undo and auto-layout (042, 046)

## Assumptions
- Until 089 merges, a component moved far off screen can also be off screen in the run view. That is accepted for the short gap.
