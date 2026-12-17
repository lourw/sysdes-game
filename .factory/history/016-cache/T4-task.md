## Goal
AC3 second half (docs/03 §5 Cache row, §7 `crash` = "Capacity 0 ... A Cache loses its warmth"): a crashed read-through Cache blocks reads — its inbound reads become errors and nothing reaches its DB — while a crashed cache-aside Cache keeps falling back silently (T2).

## Read first (only these; use the line ranges)
- `docs/03-simulation-model.md:225` (crashed read-through cache blocks reads) and `:159` (crash event = capacity 0).
- `sim/components/cache_sim.gd` (`crash`, `warm`, `pattern`): extend `crash()`.
- `sim/node_model.gd:21-32`: the `capacity <= 0` branch — with zero servers a step returns `dropped = rate, throughput = 0`. That is the whole error mechanism; the loop already counts `res["dropped"]` (simulator.gd:103) and the backward pass turns it into the node's `error_rate`.
- `tests/sim/test_cache.gd` (`test_read_through_forwards_misses`): the read-through fixture to copy.

## Do
In `sim/components/cache_sim.gd` only:
- In `crash()`, after `crashed = true; warmth = 0.0`, add: if the pattern is read-through, zero the pool: `model.servers = 0` (a down cache has no capacity; cache-aside keeps absorbing per T2, so only read-through).
- No loop, App or registry changes: throughput 0 already means no forwarding, and `warm()` is already guarded by `crashed`.

## Verify
- Append to `tests/sim/test_cache.gd`:
  - `test_read_through_crash_fails_reads`: same fixture as `test_read_through_forwards_misses` (client -> app(M) -> cache(S, read-through) -> db(M), level fill 0.005, skew 0). Step once (`edges["cache>db"] == 240.0`), then `sim._sims["cache"].crash()` and step again: `edges["cache>db"] == 0.0` (nothing forwarded), `error_rate == 1.0` (all 240 reads fail), `nodes["cache"]["error_rate"] == 1.0`, warmth reset to 0.0, and the cache stays cold (next `warm()` while crashed is a no-op).
  - `test_cache_aside_crash_still_error_free`: the T2 cache-aside fixture; after a mid-run `crash()`, `error_rate == 0.0` (guards the pattern condition).
- `factory test tests/sim/test_cache.gd` passes, then full `factory gate` (make test + make lint).

## Constraints
- Expected size: ~3 changed lines in `sim/components/cache_sim.gd` plus ~25 test lines. If much bigger, stop and report.
- Do not touch `sim/simulator.gd`, `sim/node_model.gd`, `sim/components/app_sim.gd`, `game/`.
- No restore/heal mechanism: recovery is scripted events, a later item.

## Out of scope
- A general crash/events system for other component types (docs/03 §7 `events.apply`); this task stays inside CacheSim.
- Thundering-herd tuning beyond the existing warmth reset.

## Assumptions
- DECIDED: model a crashed cache as `model.servers = 0`, reusing NodeModel's documented zero-capacity branch (dropped = rate) instead of adding an error hook to the loop.
