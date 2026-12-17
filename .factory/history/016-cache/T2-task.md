## Goal
Wire cache-aside into the tick loop (docs/03 §3, line 111): the App sends all reads to the Cache and sends the miss fraction straight to the DB itself, and while the cache is down it bypasses it (reads go to the DB, no errors). Warm the cache from the reads it receives so warmth rises from 0.

## Read first (only these; use the line ranges)
- `sim/simulator.gd:88-131` (`step()`): the forward loop. Line 98 is `model.step`; lines 113-121 are the `downs.is_empty()` guard plus the even split `split = throughput / downs.size()` times `edge_multiplier` that you generalize.
- `sim/components/app_sim.gd` (whole, 32 lines): `_amp = share + 3*(1-share)` is the App->DB unit cost your shares must reproduce when miss = 1.
- `sim/components/component_sim.gd` (whole, 39 lines): the base contract you extend; `edge_multiplier` stays for the default path.
- `sim/components/cache_sim.gd` (`miss_fraction`, `warm`, `pattern`, `crashed`): from T1.
- `tests/sim/test_simulator.gd:1-52`: fixture and hand-computed edge assertions to copy.

## Do
- `sim/components/component_sim.gd`: add two virtuals with base behavior:
  - `func warm(_in_rate: float) -> void: pass`  # only caches care
  - `func outbound_shares(_downs: Array[String], _sims: Dictionary) -> Dictionary: return {}`  # {} = default even split
- `sim/simulator.gd`, restructure the forward loop of `step()` so routing uses start-of-tick warmth and `warm()` runs once per node (including sinks):
  - capture `var in_rate: float = float(incoming.get(id, 0.0))` and pass it to `model.step`.
  - compute `var shares: Dictionary = sim.outbound_shares(downs, _sims)` (this reads warmth BEFORE warming).
  - turn the `if downs.is_empty(): ...; continue` block into `if downs.is_empty(): (unroutable as today) else: (emit edges)`, where each edge rate is `float(res["throughput"]) * (float(shares[d]) if shares.has(d) else sim.edge_multiplier(_sims[d]) / downs.size())`. Keep `snap.edges[...]` and `incoming[d] += rate` identical.
  - after that if/else (replacing the old `continue`), call `sim.warm(in_rate)` once, then continue the loop.
- `sim/components/app_sim.gd`: store `var _share: float = float(level.get("read_share", 1.0))` (reuse it for `_amp`). Override `outbound_shares`:
  - Find the first downstream that `is CacheSim` with `pattern == "cache-aside"` (its id `cache_id`); the rest are `backs`. If no such cache or `backs.is_empty()`, `return {}`.
  - `out[cache_id] = 0.0 if cache.crashed else _share` (bypass a down cache).
  - `var units: float = 3.0 * (1.0 - _share) + _share * cache.miss_fraction()`; each back gets `units / backs.size()`. When not crashed and miss = 1 this equals the old `amp`, so no-cache behavior is unchanged.

## Verify
- Append to `tests/sim/test_cache.gd`. Level `{"curve": [[0, 240.0], [300, 240.0]], "read_share": 0.9, "skew": 0.0, "cache_fill_rate": 0.005}`; design client -> app(M, mu 700) -> cache(S) and app -> db(M, 1200 units); cache-aside by default (no config). mass = 2/16 = 0.125. Hand-computed:
  - `test_cache_aside_split_and_warming` tick 1 (cold, miss 1): `edges["app>cache"] == 216.0`; `edges["app>db"] == 240*(0.3 + 0.9*1.0) = 288.0`; `nodes["db"]["rho"] == 288.0/1200.0`; cache `warmth == 1.0` (0.005*216*1 capped).
  - same test, tick 2 (hit 0.125): `edges["app>db"] == 240*(0.3 + 0.9*0.875) = 261.0`; `edges["app>cache"] == 216.0`; `error_rate == 0.0`.
  - `test_cache_aside_falls_back_when_down`: after tick 2 do `sim._sims["cache"].crash()` and step: `edges["app>cache"] == 0.0`, `edges["app>db"] == 288.0`, `error_rate == 0.0` (cache-aside degrades to full DB load, never to errors, and reads correctly see DB latency).
- `factory test tests/sim/test_cache.gd` passes and `factory test tests/sim/test_simulator.gd` still passes (e.g. `app>db == 360` amp with no cache), then full `factory gate`.

## Constraints
- Expected size: ~50 changed lines across 3 files. If much bigger, stop and report.
- The default path (empty shares, non-cache nodes) must behave bit-for-bit like today.
- Static types everywhere; `sim/` stays pure RefCounted.
- Do not touch `game/`, `sim/router.gd`, `sim/components/registry.gd`, `sim/components/cache_sim.gd`.

## Out of scope
- Read-through forwarding (T3) and crashed-read-through failures (T4): `pattern == "read-through"` downstreams keep the default even split and `is_sink() == true` this task.
- Snapshot/UI fields for warmth/hit rate; any events or restore mechanism.
- More than one cache or one backing store per App (first cache-aside cache wins; backs split evenly).

## Assumptions
- DECIDED: `outbound_shares()` returning `{}` means legacy even split; a non-empty dict gives absolute fractions of throughput with unit costs folded in (no second `edge_multiplier` pass on those edges).
- DECIDED: routing uses start-of-tick warmth; `warm()` is called once at the end of each node's turn (so cache-aside sinks still warm). This keeps the App's split and the cache's own forwarding on the same warmth snapshot.
- DECIDED: while crashed, a cache-aside App sends 0 to the cache and full load to the DB (honest fallback), not absorbing reads as fake successes.
