## Problem
Levels script failures. Load balancers notice them only after a delay, and caches lose their contents.

## Acceptance criteria
- **AC1**: `crash` sets capacity to 0 for its duration, and traffic an LB sends before the 5 s detection delay errors
- **AC2**: `degrade` multiplies capacity by a factor for its duration
- **AC3**: A cache crash resets warmth to 0 and the DB load jumps

## Constraints and references
- docs/03-simulation-model.md:245-260
- Zone outages and slow networks are out of the MVP
