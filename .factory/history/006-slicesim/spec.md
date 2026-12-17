## Problem
Playtest 1 needs a working simulation of four components to prove the fun and the engine choice before the full model is built.

## Acceptance criteria
- **AC1**: With App servers at 300 req/s each, one App saturates and its backlog grows at 400 req/s, while two Apps stay stable
- **AC2**: Each step returns a `Snapshot` with per-node metrics, per-edge rates, p99, error rate and cash
- **AC3**: The same design, level, seed and actions give identical snapshots

## Constraints and references
- Out: caches, key buckets, tracers, operations beyond adding an App, stars
- p99 here is an approximation that milestone 2 replaces with tracers
