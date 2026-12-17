## Goal
Create `sim/components/cache_sim.gd` (CacheSim): a cache with warmth that starts cold, a hit rate equal to the popularity mass of its cached buckets times warmth, and a crash that resets warmth. Register the `"cache"` type. No simulator-loop changes yet.

## Read first (only these; use the line ranges)
- `docs/03-simulation-model.md:225` (Cache row: hit rate = mass x warmth, warmth += fill_rate x misses, crash resets warmth) and `docs/03-simulation-model.md:332` (Cache S/M/L: 50k req/s, holds 2/4/8 buckets, 1 ms, $40/80/160).
- `sim/components/db_sim.gd` (whole, 21 lines): the per-type script pattern to copy (size tables in `_init`/`_mu`, `is_sink`).
- `sim/components/registry.gd:6-12` (`TYPES` const dict; it uses `preload`, bare class_names are rejected).
- `sim/key_buckets.gd` (whole): `KeyBuckets.weights(skew)` returns 16 normalized Zipf weights, bucket 0 hottest.
- `tests/sim/test_components.gd:86-96`: test style (registry creation, `assert_almost_eq` with hand-computed numbers).

## Do
- New `sim/components/cache_sim.gd`, `class_name CacheSim extends ComponentSim`, static types everywhere:
  - `var warmth: float = 0.0` (starts cold), `var crashed: bool = false`, `var pattern: String`, `var _mass: float`, `var _fill_rate: float`.
  - `_init(node, level)`: `super(node, level)`; `base_latency = 0.001`; `monthly_cost = {"S": 40.0, "M": 80.0, "L": 160.0}.get(str(node.get("size", "S")), 40.0)`; held buckets `{"S": 2, "M": 4, "L": 8}.get(size, 2)`; `_mass` = sum of `KeyBuckets.weights(float(level.get("skew", 1.0)))` over buckets `0..held-1`; `pattern = str(node.get("config", {}).get("pattern", "cache-aside"))`; `_fill_rate = float(level.get("cache_fill_rate", 0.001))`.
  - `func _mu(_node: Dictionary) -> float: return 50000.0` (all sizes).
  - `func cached_mass() -> float`, `func hit_rate() -> float` (= `_mass * warmth`), `func miss_fraction() -> float` (= `1.0 - hit_rate()`).
  - `func warm(in_rate: float) -> void`: no-op if `crashed`; else `warmth = minf(1.0, warmth + _fill_rate * in_rate * miss_fraction())`. Hit rate uses the warmth at the tick start; warming happens after.
  - `func crash() -> void`: `crashed = true; warmth = 0.0` (thundering-herd reset, docs/03:225).
  - `func is_sink() -> bool: return true` (hits are absorbed; read-through wiring is a later task).
- `sim/components/registry.gd`: add `"cache": preload("res://sim/components/cache_sim.gd"),` to `TYPES`.
- `sim/router.gd:20-26` (`ACCEPTS`): add `"cache": ["read"],`. Do NOT change `PRIORITY` (the cache tier is the pattern, not a priority).
- `docs/03-simulation-model.md`: after the §9 table (line ~338) add one line: cache warming placeholder — `fill_rate` defaults to 0.001 per miss req/s, level key `cache_fill_rate`.

## Verify
- New `tests/sim/test_cache.gd` (GUT, hand-computed; at skew 1 the 16 weights are 1/k divided by H16 = 3.380729):
  - `test_cache_tables_via_registry`: registry create `"cache", {"size": "S"}` -> `model.mu == 50000.0`, `base_latency == 0.001`, `monthly_cost == 40.0`, `is_sink()` true.
  - `test_cached_mass_skew_1`: S (2 buckets) `cached_mass()` approx `1.5 / 3.380729 = 0.4437` (tol 1e-4); M (4 buckets) approx `2.083333 / 3.380729 = 0.6162` (tol 1e-4).
  - `test_cold_starts_and_warms`: level `{"skew": 0.0, "cache_fill_rate": 0.001}` -> mass = 2/16 = 0.125, `hit_rate() == 0.0`, `miss_fraction() == 1.0`; `warm(100.0)` -> warmth 0.1, hit rate 0.0125; `warm(100000.0)` -> warmth capped at 1.0, hit rate 0.125.
  - `test_crash_resets_warmth`: warm to 1.0, `crash()` -> warmth 0.0, hit rate 0.0, `warm(100.0)` does not re-warm while crashed.
  - `test_router_accepts_cache_reads`: `Router.accepts("cache", "read")` true, `Router.accepts("cache", "write")` false.
- `factory test tests/sim/test_cache.gd` must pass, then `factory gate` (make test + lint). Commit the Godot-generated `sim/components/cache_sim.gd.uid` together with the script.

## Constraints
- Expected size: ~55 changed lines across 5 files (+ the .uid). If much bigger, stop and report.
- `sim/` is pure `RefCounted` — no Node/SceneTree/`res://game`, no global `randf`/`randi`.
- Do not touch `sim/simulator.gd`, `sim/components/app_sim.gd`, `game/`, `addons/gut/`.

## Out of scope
- Simulator loop changes, App splitting, read-through forwarding (T2/T3): `warm()` has no caller yet, `pattern` is stored but unread. That is expected.
- Crash events / player actions: `crash()` is a plain method called by tests for now; the scripted-events system arrives in a later item.
- Level validation of `skew`/`cache_fill_rate` keys.

## Assumptions
- DECIDED: file is `cache_sim.gd` to match the `*_sim.gd` convention (task title updated).
- DECIDED: `fill_rate` default 0.001/miss (100 misses/s warms in ~10 ticks = 2 s at 1x); docs record it as a placeholder.
- DECIDED: `pattern` lives in the node's `config` dict (`{"pattern": "read-through"}`), defaulting to cache-aside per docs/03:111.
