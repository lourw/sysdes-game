## Problem
The slice moves one number per edge. Caching, hot keys and per-endpoint results need rates split by request class and key bucket.

## Acceptance criteria
- **AC1**: Scaling, adding, splitting and filtering a Flow conserve total rate
- **AC2**: Zipf bucket weights for K=16 sum to 1, are uniform at skew 0, and bucket 0 grows with skew

## Constraints and references
- docs/03-simulation-model.md:65-81
- api is keyed per endpoint; static uses one bucket
