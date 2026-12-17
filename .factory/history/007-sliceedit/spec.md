## Problem
Playtest 1 needs the player to place and wire Client, Load Balancer, App Server and Database. It also shows whether `GraphEdit` is good enough.

## Acceptance criteria
- **AC1**: Clicking a palette button adds that component to both the canvas and the `Design`
- **AC2**: Dragging a wire adds an edge to the `Design`, and a refused edge shows its reason without drawing a wire
- **AC3**: Plus and minus on an App Server change its instance count, never below 1

## Constraints and references
- Out: undo, templates, inspector, port types, styling
- docs/05-mvp-scope.md:52-63
