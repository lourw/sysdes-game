extends GutTest

## Cache crash from level events (docs/03 §7 + Cache row): the crash window
## [20, 25) resets warmth to 0 and takes the cache out of service; the App
## bypasses it (cache-aside) and the DB carries the full read load — the
## thundering herd. With skew 0.0 an S cache holds 2 of 16 buckets, mass
## 0.125, so warm miss fraction = 0.875 and DB units per req =
## 3 * 0.1 + 0.9 * miss.

const LEVEL := {
	"curve": [[0, 100.0], [300, 100.0]],
	"read_share": 0.9,
	"skew": 0.0,
	"events": [{"kind": "crash", "node": "cache", "at": 20, "duration": 5}],
}


func _design() -> Design:
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("app", "app", {"size": "S"})
	d.add_node("cache", "cache", {"size": "S"})
	d.add_node("db", "db", {"size": "M"})
	d.add_edge("client", "app")
	d.add_edge("app", "cache")
	d.add_edge("app", "db")
	return d


func test_cache_crash_thundering_herd() -> void:
	var sim := Simulator.new(_design(), LEVEL, 12345)
	var cache: CacheSim = sim._sims["cache"]
	# Ticks 0-19: cache warms (0.001 * 90/s reaches 1.0 by ~tick 12).
	var s: Snapshot = sim.step()
	while s.tick < 19:
		s = sim.step()
	assert_almost_eq(cache.warmth, 1.0, 0.0001, "warm by tick 19")
	assert_almost_eq(float(s.edges["app>cache"]), 90.0, 0.0001)
	assert_almost_eq(float(s.edges["app>db"]), 108.75, 0.0001,
		"DB load 100*(0.3 + 0.9*0.875) while warm")
	# Tick 20: crash starts — cold, out of service, App bypasses it.
	s = sim.step()
	assert_eq(s.tick, 20)
	assert_true(cache.crashed, "crash event fires on its tick")
	assert_eq(cache.warmth, 0.0, "crash resets warmth")
	assert_almost_eq(float(s.edges["app>cache"]), 0.0, 0.0001,
		"App bypasses the dead cache")
	assert_almost_eq(float(s.edges["app>db"]), 120.0, 0.0001,
		"herd: DB load jumps 108.75 -> 120 = 100*(0.3 + 0.9*1.0)")
	# Ticks 21-24: window still open, no re-warming while crashed.
	while s.tick < 24:
		s = sim.step()
		assert_eq(cache.warmth, 0.0, "no re-warming inside the crash window")
	assert_almost_eq(float(s.edges["app>db"]), 120.0, 0.0001)
	# Tick 25: window ends — back in service but cold, so the herd continues
	# while it re-warms.
	s = sim.step()
	assert_eq(s.tick, 25)
	assert_false(cache.crashed, "revives at window end")
	assert_almost_eq(float(s.edges["app>cache"]), 90.0, 0.0001,
		"reads return to the cache")
	assert_almost_eq(float(s.edges["app>db"]), 120.0, 0.0001,
		"cold cache: full read load still on the DB")


func test_rolling_deploy_during_a_crash_keeps_the_pool() -> void:
	# Regression: a crash must never change the pool's server count, only
	# zero its capacity. The old read-through crash() set servers to 0 and
	# revive() restored them, so a rolling deploy that dipped the already-
	# zeroed pool came back one server high, and a revive landing mid-dip
	# pushed the count negative.
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("app", "app", {"size": "S"})
	d.add_node("cache", "cache", {"size": "S", "config": {"pattern": "read-through"}})
	d.add_node("db", "db", {"size": "M"})
	d.add_edge("client", "app")
	d.add_edge("app", "cache")
	d.add_edge("cache", "db")
	var level := {
		"curve": [[0, 50.0], [300, 50.0]],
		"read_share": 0.9,
		"events": [{"kind": "crash", "node": "cache", "at": 2, "duration": 10}],
	}
	var sim := Simulator.new(d, level, 12345)
	var cache: CacheSim = sim.component("cache") as CacheSim
	# 5 steps: ticks 0..4, the crash window [2, 12) opens at tick 2.
	for i in range(5):
		var s: Snapshot = sim.step()
		assert_true(cache.model.servers >= 0, "servers >= 0 at tick %d" % s.tick)
	sim.queue_action({"kind": "deploy", "node": "cache", "strategy": "rolling",
		"batch": 1, "release": {}})
	for i in range(100):
		var s: Snapshot = sim.step()
		assert_true(cache.model.servers >= 0, "servers >= 0 at tick %d" % s.tick)
		assert_true(int(s.nodes["cache"]["servers"]) >= 0,
			"snap servers >= 0 at tick %d" % s.tick)
	assert_eq(cache.model.servers, 1,
		"pool intact: 1 server after a crash + rolling deploy overlap")
