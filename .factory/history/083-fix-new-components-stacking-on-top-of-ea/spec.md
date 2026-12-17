## Repro
1. Open the build view, which starts with a client.
2. Press Add lb, Add app and Add db.

## Expected
Each new component appears in its own spot, with nothing overlapping.

## Actual
All four sit at the canvas's top-left corner, on top of each other. Measured headless on Godot 4.7.2: every node has `position_offset` (0, 0) and the same global position.

## Suspected area
- `game/build/build_view.gd:47-60`: `add_component` sets `node.position`, but GraphEdit places its children from `position_offset` and overwrites `position`
- The 100 px vertical step is also too small: an app node measures 111 px tall

## Acceptance criteria
- **AC1**: a regression test reproduces the bug and passes after the fix: after adding client, lb, app and db, no two components' rectangles overlap
- **AC2**: each new component's `position_offset` equals the position stored for it in the design

## Out of scope
- Saving positions after the player drags a component
- Auto-layout, and reusing the gaps left by deleted components
