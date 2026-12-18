extends GutTest

## Per-type provisioning times (docs/02:112-121, docs/03:296): a cache boots
## in 30 s and a queue in 45 s, both with no LB health check, and a new cache
## server joins cold — the pool's warmth spreads x (n-1)/n so it contributes
## no cached content (docs/03 "New cache" row).

const LEVEL := {
	"curve": [[0, 100.0], [300, 100.0]],
	"read_share": 0.9,
	"skew": 0.0,
}


func _cache_design() -> Design:
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("app", "app", {"size": "S"})
	d.add_node("cache", "cache", {"size": "S"})
	d.add_node("db", "db", {"size": "M"})
	d.add_edge("client", "app")
	d.add_edge("app", "cache")
	d.add_edge("app", "db")
	return d


func test_cache_provision_joins_after_30_ticks() -> void:
	# AC1: add_app on a cache boots 30 s with no health check (30, not 65);
	# the server joins at tick 30 and the pool warmth dilutes x 1/2 before
	# this tick's warming (mass 0.125 at skew 0, fill 0.001, 90 reads/s).
	var sim := Simulator.new(_cache_design(), LEVEL, 12345)
	var cache: CacheSim = sim._sims["cache"]
	sim.queue_action({"kind": "add_app", "node": "cache"})
	var s: Snapshot = sim.step()  # tick 0
	assert_eq(s.nodes["cache"]["booting"], [30], "30 s boot, not 65")
	for i in range(1, 30):  # ticks 1..29: op still alive
		assert_eq(sim.operations.size(), 1, "tick %d" % i)
		s = sim.step()
	assert_eq(s.nodes["cache"]["booting"], [1], "tick 29: last boot tick")
	var w29: float = cache.warmth
	s = sim.step()  # tick 30: server joins rotation, op gone
	assert_eq(sim.operations.size(), 0)
	assert_eq(cache.model.servers, 2)
	assert_eq(s.nodes["cache"]["booting"], [])
	assert_almost_eq(float(s.nodes["cache"]["rho"]), 90.0 / 100000.0, 0.0001,
		"90 reads over 2 x 50k servers")
	assert_almost_eq(cache.warmth,
		0.5 * w29 + 0.001 * 90.0 * (1.0 - 0.125 * 0.5 * w29), 0.0001,
		"tick 30 warms from the halved warmth")


func test_new_cache_server_joins_cold() -> void:
	# Unit: on_server_joined spreads the pool's warmth x (n-1)/n, so the
	# new server holds nothing cached and adds no cached content.
	var c := CacheSim.new({"size": "S"}, {"skew": 0.0})
	c.warm(100.0)
	assert_almost_eq(c.warmth, 0.1, 1e-9, "0.001 * 100 * 1.0 miss")
	c.model.servers = 2
	c.on_server_joined()
	assert_almost_eq(c.warmth, 0.05, 1e-9, "0.1 * 1/2")


func test_queue_boots_in_45_ticks() -> void:
	# docs/02:120: queue + workers boot in 45 s, no health check.
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("app", "app", {"size": "S"})
	d.add_node("db", "db", {"size": "M"})
	d.add_node("queue", "queue")
	d.add_node("worker", "worker")
	d.add_edge("client", "app")
	d.add_edge("app", "db")
	d.add_edge("app", "queue")
	d.add_edge("queue", "worker")
	var sim := Simulator.new(d, {"curve": [[0, 100.0], [300, 100.0]]}, 12345)
	sim.queue_action({"kind": "add_app", "node": "queue"})
	var s: Snapshot = sim.step()  # tick 0
	assert_eq(s.nodes["queue"]["booting"], [45], "45 s boot")
	for i in range(1, 45):  # ticks 1..44: op still alive
		assert_eq(sim.operations.size(), 1, "tick %d" % i)
		s = sim.step()
	assert_eq(s.nodes["queue"]["booting"], [1], "tick 44: last boot tick")
	sim.step()  # tick 45: joins rotation
	assert_eq(sim.operations.size(), 0)
	assert_eq(sim._sims["queue"].model.servers, 2)
