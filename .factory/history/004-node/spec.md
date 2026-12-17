## Problem
Every processing component shares one pool-and-queue formula. It is the base of the simulation and has to match hand-computed values.

## Acceptance criteria
- **AC1**: Below saturation, wait matches the Sakasegawa formula within 1% of hand-computed fixtures
- **AC2**: At or above saturation, backlog grows by `(rate - capacity) * dt`, then drains once the rate falls
- **AC3**: Requests beyond `max_queue` are counted as dropped

## Constraints and references
- Out: timeouts, backpressure, components
- docs/03-simulation-model.md:178-210 is the spec. Keep this class final quality, since milestone 2 reuses it
