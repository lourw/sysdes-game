## Problem
Levels describe traffic as a rate curve plus endpoints with work. The sim needs that turned into flows each tick, the same way every run.

## Acceptance criteria
- **AC1**: Rates interpolate linearly between keyframes and hold after the last one
- **AC2**: Noise is identical for the same seed and differs for another seed
- **AC3**: Endpoint work expands to the right fan-out: 1,000 req/s of an endpoint with 3 reads gives 3,000 reads/s

## Constraints and references
- docs/03-simulation-model.md:30-96
- Fan-out happens in the App Server, so expose it as a function it calls
