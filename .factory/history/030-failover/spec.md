## Problem
PetCoin is built around a DB crash. A standby turns minutes of downtime into about 30 seconds.

## Acceptance criteria
- **AC1**: With a standby, writes error for about 30 s after a crash and then recover on the promoted node
- **AC2**: Without a standby, writes fail until a much longer restore from backup ends
- **AC3**: A standby adds about one DB's monthly cost and serves no traffic

## Constraints and references
- docs/02-core-loop.md:142-148
- Manual promotion and DB resize are out of the MVP
