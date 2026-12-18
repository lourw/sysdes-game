## Problem
Read-heavy levels need replicas that take reads off the primary but never accept writes.

## Acceptance criteria
- **AC1**: Reads prefer healthy replicas, and writes always go to the primary
- **AC2**: Replica saturation and crash behave like any server pool, and reads return to the primary when all replicas are down

## Constraints and references
- docs/03-simulation-model.md:211-230
