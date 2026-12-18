## Problem
`LevelValidator` only knows client, lb, app and db, so a level whose palette lists cache, replica, cdn, queue or worker is rejected as having an unknown component, although the sim supports all nine. Found by reading the code. It would block Purrfect Pics (item 056), which needs a cache or a replica.
## Repro
Validate the sourdough_slice level data with `"palette": ["client", "cache"]`.
## Expected
No errors.
## Actual
One error: `palette: unknown component cache`.
## Acceptance criteria
- **AC1**: A regression test proves that a level palette listing all nine registered component types validates without errors, and an unregistered type is still rejected by name
## Out of scope
- Showing the palette in the editor (item 040)
