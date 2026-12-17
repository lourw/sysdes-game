## Problem
Levels are data. A typo in a level file should fail a test with a clear message, not break a run.

## Acceptance criteria
- **AC1**: A valid level file loads into a typed Level
- **AC2**: A file with a missing field, unknown component or bad endpoint reports the file and field
- **AC3**: Every file in `data/levels/` validates in the test suite

## Constraints and references
- docs/03-simulation-model.md:30-96
- docs/05-mvp-scope.md:131-136
- Covers client, business model, endpoints, curve, events, releases, palette, targets, forecast mode. Later items extend it
