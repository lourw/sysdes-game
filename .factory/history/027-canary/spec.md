## Problem
Canary limits how many users a bad release can hurt, at the price of time.

## Acceptance criteria
- **AC1**: Traffic to the new version steps 5%, 25%, 100%
- **AC2**: Halting at a step returns all traffic to the old version

## Constraints and references
- docs/02-core-loop.md:123-133
- docs/03-simulation-model.md:262-290
