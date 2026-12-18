## Problem
Pressing Launch hides the canvas and opens a separate run screen with redrawn copies of the components and no wires. It feels like going to a new page, and players lose sight of the system they just built. The owner asked for the run to happen on the canvas itself.

## Acceptance criteria
- **AC1**: The build canvas stays visible through build, run and result, and metrics and "+ server" appear on the player's own component nodes
- **AC2**: During a run and its result the design can't change: palette buttons and the instance - / + are disabled or hidden, and wiring and deleting do nothing. Panning, zooming and moving nodes still work
- **AC3**: Traffic dots travel along the drawn, curved wires, and stay on them after the player pans, zooms or moves a node
- **AC4**: No run UI overlaps: the HUD clears the canvas toolbar and speed buttons, and components stacked by the palette don't cover each other while showing metrics
- **AC5**: An app's instance count shows its live number of servers during a run

## Out of scope
- Retry still empties the canvas (docs/02-core-loop.md, "Failing")
- Adding, removing or rewiring components during a run (items 052 and 054)

## Assumptions
- Item 084 only saves moved positions to the design; its fit-to-view task was dropped because there is no second view to fit
- When the run ends the dots disappear, and the final metrics stay readable behind the result panel
