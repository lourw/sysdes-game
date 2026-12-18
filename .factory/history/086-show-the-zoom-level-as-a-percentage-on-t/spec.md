## Problem
The canvas toolbar's zoom reset button shows Godot's "1" icon (for 1:1). Players don't recognize it, and nothing shows the current zoom level.

## Acceptance criteria
- **AC1**: the zoom reset button shows the current zoom as a percentage instead of the "1" icon: "100%" at the start, and "150%" at zoom 1.5
- **AC2**: pressing the button returns the zoom to 1.0 and its text to "100%"

## Out of scope
- The other toolbar icons, zoom limits and zoom step

## Assumptions
- The text follows the live zoom level instead of always reading "100%", so the button never shows a wrong value.
