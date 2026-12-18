## Problem
Nothing in the build view says how to pan, zoom, connect or delete, so a first-time player gets stuck. Space + drag is also unreliable: measured headless, it does nothing until the canvas has keyboard focus, for example right after pressing an Add button.

## Acceptance criteria
- **AC1**: the build view always shows a short controls list that covers moving the canvas, zooming, moving a component, connecting, disconnecting and deleting
- **AC2**: holding Space and left-dragging moves the canvas as soon as the build view opens, and right after an Add button is pressed

## Out of scope
- The tutorial level (070) and per-component introductions (063)
- Toolbar tooltips: Godot already shows them on hover
- Changing what the scroll wheel does

## Assumptions
- The list sits under the Add buttons, where it covers neither the canvas nor the minimap, and it can't be dismissed.
