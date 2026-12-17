## Problem
Chapter 1 teaches caching. Hit rate, cold starts and the difference between cache-aside and read-through have to behave honestly.

## Acceptance criteria
- **AC1**: Hit rate equals the popularity of the cached buckets times warmth, and warmth rises from 0 as misses fill it
- **AC2**: Cache-aside: the App sends misses to the DB itself, and falls back to the DB when the cache is down
- **AC3**: Read-through: the Cache forwards misses to its own downstream, and a crashed cache fails reads

## Constraints and references
- docs/03-simulation-model.md:104-118
- docs/03-simulation-model.md:211-230
