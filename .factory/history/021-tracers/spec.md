## Problem
Mean latency hides tails. Targets and revenue depend on p95 and p99, per endpoint as well as overall.

## Acceptance criteria
- **AC1**: 200 tracers per tick walk the graph in proportion to the flow split
- **AC2**: p50, p95 and p99 are reported overall and per endpoint, and a single M/M/1 node's p99 is within 10% of theory over many ticks

## Constraints and references
- docs/03-simulation-model.md:232-243
- Tracer draws use their own RNG derived from the run seed
