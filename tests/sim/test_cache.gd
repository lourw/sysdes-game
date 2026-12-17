extends GutTest

## CacheSim warmth + hit rate (docs/03 §Cache row, §9 table):
## hit rate = cached popularity mass x warmth; warmth starts at 0 and
## rises by fill_rate x misses; a crash resets warmth (thundering herd).
## At skew 1 the 16 KeyBuckets weights are 1/k / H16 with H16 = 3.380729.


func test_cache_tables_via_registry() -> void:
	# docs/03:332: cache mu 50k all sizes, base 1 ms, cost 40/80/160.
	var c: ComponentSim = ComponentRegistry.create("cache", {"size": "S"}, {})
	assert_eq(c.model.mu, 50000.0, "cache mu 50k")
	assert_eq(c.base_latency, 0.001, "cache base latency 1 ms")
	assert_eq(c.monthly_cost, 40.0, "cache S cost $40")
	assert_true(c.is_sink(), "cache absorbs hits")


func test_cached_mass_skew_1() -> void:
	# S holds 2 buckets: (1 + 1/2) / H16 = 1.5 / 3.380729.
	var s: CacheSim = ComponentRegistry.create("cache", {"size": "S"}, {"skew": 1.0})
	assert_almost_eq(s.cached_mass(), 1.5 / 3.380729, 1e-4, "S mass = 2 hottest buckets")
	# M holds 4 buckets: (1 + 1/2 + 1/3 + 1/4) / H16.
	var m: CacheSim = ComponentRegistry.create("cache", {"size": "M"}, {"skew": 1.0})
	assert_almost_eq(m.cached_mass(), 2.083333 / 3.380729, 1e-4, "M mass = 4 hottest buckets")


func test_cold_starts_and_warms() -> void:
	# Uniform skew: mass = 2/16 = 0.125; warmth 0 -> no hits.
	var level: Dictionary = {"skew": 0.0, "cache_fill_rate": 0.001}
	var c: CacheSim = ComponentRegistry.create("cache", {"size": "S"}, level)
	assert_almost_eq(c.cached_mass(), 0.125, 1e-6, "uniform mass 2 buckets of 16")
	assert_eq(c.hit_rate(), 0.0, "cold cache has zero hit rate")
	assert_eq(c.miss_fraction(), 1.0, "cold cache misses everything")
	# warm(100): warmth += 0.001 * 100 * 1.0 = 0.1 -> hit 0.125 * 0.1.
	c.warm(100.0)
	assert_almost_eq(c.warmth, 0.1, 1e-9, "warmth after one warm tick")
	assert_almost_eq(c.hit_rate(), 0.0125, 1e-9, "hit rate = mass x warmth")
	# Huge miss rate caps warmth at 1.0 -> hit rate = mass.
	c.warm(100000.0)
	assert_eq(c.warmth, 1.0, "warmth capped at 1.0")
	assert_almost_eq(c.hit_rate(), 0.125, 1e-9, "fully warm hit rate = mass")


func test_crash_resets_warmth() -> void:
	var level: Dictionary = {"skew": 0.0, "cache_fill_rate": 0.001}
	var c: CacheSim = ComponentRegistry.create("cache", {"size": "S"}, level)
	c.warm(100000.0)  # warm to 1.0
	assert_eq(c.warmth, 1.0, "warm before crash")
	c.crash()
	assert_eq(c.warmth, 0.0, "crash resets warmth (thundering herd)")
	assert_eq(c.hit_rate(), 0.0, "crashed cache serves no hits")
	c.warm(100.0)
	assert_eq(c.warmth, 0.0, "no re-warming while crashed")


func test_router_accepts_cache_reads() -> void:
	assert_true(Router.accepts("cache", "read"), "cache accepts reads")
	assert_false(Router.accepts("cache", "write"), "cache never takes writes")


## Cache-aside wiring in the tick loop (docs/03 §3): the App sends all
## reads to the Cache and the miss fraction straight to the DB itself,
## and bypasses the cache while it is down. Uniform skew: S mass = 2/16.

const ASIDE_LEVEL := {
	"curve": [[0, 240.0], [300, 240.0]],
	"read_share": 0.9,
	"skew": 0.0,
	"cache_fill_rate": 0.005,
}


func _aside_design() -> Design:
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("app", "app", {"size": "M"})  # mu 700, stable at 240
	d.add_node("cache", "cache", {"size": "S"})  # cache-aside by default
	d.add_node("db", "db", {"size": "M"})  # 1200 units/s
	d.add_edge("client", "app")
	d.add_edge("app", "cache")
	d.add_edge("app", "db")
	return d


func test_cache_aside_split_and_warming() -> void:
	var sim := Simulator.new(_aside_design(), ASIDE_LEVEL, 12345)
	# Tick 1, cold (miss 1.0): reads 0.9 * 240 = 216 to the cache; the App
	# sends 240 * (3 * 0.1 + 0.9 * 1.0) = 288 DB units straight to the DB.
	var s: Snapshot = sim.step()
	assert_almost_eq(float(s.edges["app>cache"]), 216.0, 0.0001, "all reads to the cache")
	assert_almost_eq(float(s.edges["app>db"]), 288.0, 0.0001, "cold cache: full DB load")
	assert_almost_eq(float(s.nodes["db"]["rho"]), 288.0 / 1200.0, 0.0001, "DB takes 288 of 1200")
	assert_eq(float(sim._sims["cache"].warmth), 1.0, "warmth 0.005 * 216 * 1 capped at 1.0")
	# Tick 2, warmth 1.0 -> hit 0.125, miss 0.875: DB units
	# 0.3 + 0.9 * 0.875 = 1.0875 -> 240 * 1.0875 = 261.
	s = sim.step()
	assert_almost_eq(float(s.edges["app>db"]), 261.0, 0.0001, "hits cut the DB load")
	assert_almost_eq(float(s.edges["app>cache"]), 216.0, 0.0001, "reads unchanged")
	assert_eq(float(s.error_rate), 0.0, "served reads never error")


## Read-through wiring (docs/03 §3 line 112): the Cache is no longer a
## sink; it forwards its miss fraction to its own downstream and absorbs
## hits. Same uniform-skew numbers: S mass = 2/16 = 0.125.

const THROUGH_LEVEL := {
	"curve": [[0, 240.0], [300, 240.0]],
	"read_share": 0.9,
	"skew": 0.0,
	"cache_fill_rate": 0.005,
}


func _through_design() -> Design:
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("app", "app", {"size": "M"})  # mu 700, stable at 240
	d.add_node("cache", "cache", {
		"size": "S",
		"config": {"pattern": "read-through"},
	})
	d.add_node("db", "db", {"size": "M"})  # 1200 units/s
	d.add_edge("client", "app")
	d.add_edge("app", "cache")
	d.add_edge("cache", "db")
	return d


func test_read_through_forwards_misses() -> void:
	var sim := Simulator.new(_through_design(), THROUGH_LEVEL, 12345)
	# Tick 1, cold (miss 1.0): the App forwards all 240 to the cache and
	# the cache forwards the full miss fraction on to the DB.
	var s: Snapshot = sim.step()
	assert_almost_eq(float(s.edges["app>cache"]), 240.0, 0.0001, "all traffic to the cache")
	assert_almost_eq(float(s.edges["cache>db"]), 240.0, 0.0001, "cold cache forwards every read")
	assert_eq(float(sim._sims["cache"].warmth), 1.0, "warmth 0.005 * 240 * 1 capped at 1.0")
	assert_almost_eq(float(s.nodes["db"]["rho"]), 240.0 / 1200.0, 0.0001, "DB takes 240 of 1200")
	assert_eq(float(s.error_rate), 0.0, "served reads never error")
	# Tick 2, warmth 1.0 -> hit 0.125: the cache absorbs hits, the DB
	# sees 240 * 0.875 = 210, less than the App sent.
	s = sim.step()
	assert_almost_eq(float(s.edges["cache>db"]), 210.0, 0.0001, "hits absorbed on the cache edge")
	assert_almost_eq(float(s.edges["app>cache"]), 240.0, 0.0001, "App flow unchanged")


func test_read_through_without_downstream_is_unroutable() -> void:
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("app", "app", {"size": "M"})
	d.add_node("cache", "cache", {
		"size": "S",
		"config": {"pattern": "read-through"},
	})
	d.add_edge("client", "app")
	d.add_edge("app", "cache")
	var sim := Simulator.new(d, THROUGH_LEVEL, 12345)
	# Read-through cache with nowhere to forward: "read" is unroutable
	# and all 240 of 240 throughput fails (non-sink with no downstream).
	var s: Snapshot = sim.step()
	assert_eq(s.nodes["cache"]["unroutable"], ["read"], "read has nowhere to go")
	assert_eq(float(s.error_rate), 1.0, "240 of 240 fail")


func test_cache_aside_falls_back_when_down() -> void:
	var sim := Simulator.new(_aside_design(), ASIDE_LEVEL, 12345)
	sim.step()
	sim.step()
	sim._sims["cache"].crash()
	# Cache down: the App bypasses it; reads go to the DB (full load,
	# honest latency) and never turn into errors.
	var s: Snapshot = sim.step()
	assert_eq(float(s.edges["app>cache"]), 0.0, "down cache is bypassed")
	assert_almost_eq(float(s.edges["app>db"]), 288.0, 0.0001, "full DB load while down")
	assert_eq(float(s.error_rate), 0.0, "cache-aside degrades, never errors")


## Crashed read-through cache (docs/03 Cache row, §7 crash = capacity 0):
## the dead cache blocks reads — its inbound reads become errors and
## nothing reaches the DB — while cache-aside keeps degrading silently.

func test_read_through_crash_fails_reads() -> void:
	var sim := Simulator.new(_through_design(), THROUGH_LEVEL, 12345)
	var s: Snapshot = sim.step()
	assert_almost_eq(float(s.edges["cache>db"]), 240.0, 0.0001, "tick 1 forwards reads")
	sim._sims["cache"].crash()
	s = sim.step()
	assert_almost_eq(float(s.edges["cache>db"]), 0.0, 0.0001, "crashed cache forwards nothing")
	assert_eq(float(s.error_rate), 1.0, "all 240 reads fail")
	assert_eq(float(s.nodes["cache"]["error_rate"]), 1.0, "the cache itself errors")
	assert_eq(float(sim._sims["cache"].warmth), 0.0, "crash resets warmth")
	sim._sims["cache"].warm(10000.0)
	assert_eq(float(sim._sims["cache"].warmth), 0.0, "stays cold while crashed")


func test_cache_aside_crash_still_error_free() -> void:
	var sim := Simulator.new(_aside_design(), ASIDE_LEVEL, 12345)
	sim.step()
	sim._sims["cache"].crash()
	# Pattern guard: only read-through zeroes capacity, so a crashed
	# cache-aside still absorbs and the App bypass keeps errors at 0.
	var s: Snapshot = sim.step()
	assert_eq(float(s.error_rate), 0.0, "crashed cache-aside never errors")
