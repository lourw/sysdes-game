## Problem
The factory never opens the web build, so browser-only problems reach the owner first. One example is the status symbols the web font couldn't draw (item 088). Godot draws the whole game on one canvas, so a browser test can't find buttons by itself. The game has to say where they are, and the test then uses the real mouse.

## Acceptance criteria
- **AC1**: With `?smoke=1` (or `--smoke` on desktop) the game prints its state and the screen positions of its buttons and ports whenever they change, and shortens the level to 60 ticks. It performs no player actions itself. Without the flag, nothing changes
- **AC2**: `make test-web` plays one full loop in headless Chromium with Playwright's real mouse: add components, drag wires, Launch, result, Retry. It exits 0 on success, and non-zero on a console error, a page error or a missing step
- **AC3**: A successful run saves one screenshot each of the build, run and result states

## Out of scope
- Adding it to the factory gate; the owner decides that once it has proven reliable
- Comparing screenshots with saved images, and Firefox

## Assumptions
- Node and a Playwright Chromium download are accepted as development-only dependencies
