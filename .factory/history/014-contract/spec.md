## Problem
The slice simulator special-cases four types. Adding components safely needs one contract and a forward and backward pass that know nothing about pairs of components.

## Acceptance criteria
- **AC1**: Client, LB, App and DB run through `ComponentSim` with no type checks in the simulator loop
- **AC2**: Response time at a node equals its own latency plus the traffic-weighted downstream response time
- **AC3**: The graph order is recomputed only when the graph changes

## Constraints and references
- docs/03-simulation-model.md:98-176
- Keep the slice playable: update game/ callers if Snapshot changes
