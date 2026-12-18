## Problem
All prices are placeholders. The game promises that cost intuition carries over, so each number needs a source.

## Acceptance criteria
- **AC1**: Every MVP row of the mapping table has a us-east-1 on-demand price in `data/calibration.json`
- **AC2**: A test fails if any entry lacks a `value`, `unit`, `source` URL and `retrieved` date

## Constraints and references
- docs/07-aws-calibration.md:11-35
- Needs web access. Never write a price from memory: if a source can't be opened, mark the entry `unverified` and report it
- The owner should spot-check these
