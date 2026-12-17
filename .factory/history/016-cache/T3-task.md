## Goal
Read-through pattern (docs/03 §3 line 112, §5 Cache row): a Cache with `config.pattern == "read-through"` is no longer a sink — it forwards its miss fraction to its own downstream, absorbing hits. A cache-aside Cache keeps T2 behavior untouched.

## Read first (only these; use the line ranges)
- `docs/03-simulation-model.md:110-113` (read-through routing rule) and `:225` (Cache row).
- `sim/components/cache_sim.gd` (whole): `pattern`, `miss_fraction`, `warm` from T1; `is_sink()` currently returns `true` unconditionally — that is what you change.
- `sim/components/app_sim.gd` (`outbound_shares` from T2): the pattern for returning absolute shares; note it only matches `pattern == "cache-aside"`, so a read-through cache falls to the default even split — App needs no change.
- `sim/simulator.gd:104-121`: how `outbound_shares` feeds edge rates and how `forward_classes()` drives `res["unroutable"]`.
- `tests/sim/test_cache.gd` (T2's `test_cache_aside_split_and_warming`): fixture and hand-computed style to copy.

## Do
In `sim/components/cache_sim.gd` only:
- `func is_sink() -> bool: return pattern != "read-through"` (cache-aside absorbs all reads; read-through passes misses on).
- `func forward_classes() -> Array[String]: return [] if is_sink() else ["read"]` (so a read-through cache with no downstream reports "read" unroutable).
- Override `outbound_shares(downs, _sims)`: if `pattern != "read-through"` or `downs.is_empty()`, return `{}`. Else each downstream gets `miss_fraction() / downs.size()` — hits are absorbed because the shares sum below 1.0 (`miss_fraction()` reads the warmth at the tick start; the loop warms after routing).
- No simulator, App or registry changes.

## Verify
- Append to `tests/sim/test_cache.gd`. Level `{"curve": [[0, 240.0], [300, 240.0]], "read_share": 0.9, "skew": 0.0, "cache_fill_rate": 0.005}`; design client -> app(M) -> cache(S, `{"config": {"pattern": "read-through"}}`) -> db(M, 1200 units). mass = 2/16 = 0.125. Hand-computed:
  - `test_read_through_forwards_misses`:
    tick 1 (cold, miss 1): `edges["app>cache"] == 240.0`; `edges["cache>db"] == 240.0`; cache `warmth == 1.0` (0.005*240*1 capped); `nodes["db"]["rho"] == 240.0/1200.0`; `error_rate == 0.0`.
    tick 2 (hit 0.125): `edges["cache>db"] == 240.0*0.875 = 210.0` (hits absorbed, DB sees less than the App); `edges["app>cache"] == 240.0`.
  - `test_read_through_without_downstream_is_unroutable`: design client -> app(M) -> cache(S, read-through) only. Step once: `nodes["cache"]["unroutable"] == ["read"]` and `error_rate == 1.0` (240 of 240 fail: non-sink with no downstream).
- `factory test tests/sim/test_cache.gd` passes (cache-aside tests from T2 included), then full `factory gate`.

## Constraints
- Expected size: ~15 changed lines in `sim/components/cache_sim.gd` plus ~35 test lines. If much bigger, stop and report.
- Do not touch `sim/simulator.gd`, `sim/components/app_sim.gd`, `game/`, `sim/router.gd`.
- Static types everywhere; `sim/` stays pure RefCounted; no global rand.

## Out of scope
- A crashed read-through cache failing reads (T4): `crash()` must keep working as in T1/T2, but no capacity changes here.
- Write traffic taking a side path around a read-through cache (request classes come later; the scalar model routes the whole App flow through the cache).

## Assumptions
- DECIDED: read-through misses travel the cache's own edges at unit cost 1.0 (no write amplification on the cache->DB edge), matching `ComponentSim.edge_multiplier`'s base value.
- DECIDED: `pattern` is read once in `_init` from the node's `config`; flipping it mid-run is not supported.
