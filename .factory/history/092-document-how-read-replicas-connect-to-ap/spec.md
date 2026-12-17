## Problem
The docs don't say how a read replica is connected. Tickets 017 (replicas) and 041 (port rules) are built from these docs, so the rule has to be there first. The owner agreed on 2026-12-17: players wire apps to replicas, and replication from the primary is automatic.

## Acceptance criteria
- **AC1**: `docs/03-simulation-model.md` says an app must be wired to each replica it reads from and to the primary for writes, and that a replica with no app wired to it serves nothing but still costs money
- **AC2**: The docs say replication from the primary is automatic, can't be wired by hand, carries no requests, and is shown as a dashed line

## Out of scope
- Any code; the dashed line has its own item

## Assumptions
- Replication lag stays cosmetic, as the docs already say
