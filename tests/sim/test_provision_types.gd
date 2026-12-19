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

# Same level with running costs actually burning: 600 ticks per month
# (docs/02), no business model so earn() is 0 and cash deltas are burn.
const BILL_LEVEL := {
	"curve": [[0, 100.0], [300, 100.0]],
	"read_share": 0.9,
	"skew": 0.0,
	"ticks_per_month": 600.0,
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


func test_new_cache_bills_now_and_serves_after_boot() -> void:
	# AC1: add_node joins a cache S ($40/month) to the live design unwired,
	# bills it from the tick the order applies, and its first server joins
	# after the 30 s cache boot: the pool stays empty through tick 29.
	# Both sims earn nothing (no business model), so the cash difference
	# between them IS the extra burn, to the cent.
	var base := Simulator.new(_cache_design(), BILL_LEVEL, 12345)
	var sim := Simulator.new(_cache_design(), BILL_LEVEL, 12345)
	sim.queue_action({"kind": "add_node", "node": "cache2", "type": "cache",
		"props": {"size": "S", "position": [0.4, 0.6]}})
	var b: Snapshot = base.step()
	var s: Snapshot = sim.step()  # tick 0: ordered, billed, pool still empty
	assert_true(s.nodes.has("cache2"), "the node is live this tick")
	assert_eq(int(sim._design.nodes["cache2"]["count"]), 1)
	for e in sim._design.edges:
		assert_false(e.has("cache2"), "starts unwired")
	assert_eq(sim._sims["cache2"].model.servers, 0, "no capacity until boot")
	assert_eq(s.nodes["cache2"]["booting"], [30])
	assert_almost_eq(b.cash - s.cash, 40.0 / 600.0, 0.0001,
		"burn per tick rises by 40.0 / 600.0 on the first tick")
	for i in range(1, 30):  # ticks 1..29: billed every tick, still booting
		b = base.step()
		s = sim.step()
		assert_eq(sim._sims["cache2"].model.servers, 0, "tick %d" % i)
		assert_almost_eq(b.cash - s.cash, 40.0 * float(i + 1) / 600.0, 0.0001,
			"tick %d: the booting node keeps billing" % i)
	s = sim.step()  # tick 30: the server joins rotation
	assert_eq(sim._sims["cache2"].model.servers, 1)


func test_add_node_refusals() -> void:
	# AC2: duplicate id, unknown type (client included) and a second
	# primary db are refused at queue time with a reason, and a refused
	# action never reaches action_log. Queued add_node actions count.
	var sim := Simulator.new(_cache_design(), BILL_LEVEL, 12345)
	assert_eq(sim.queue_action({"kind": "add_node", "node": "app",
		"type": "cache"}), "Node already exists")
	assert_eq(sim.queue_action({"kind": "add_node", "node": "cache9",
		"type": "sprocket"}), "Unknown component")
	assert_eq(sim.queue_action({"kind": "add_node", "node": "c9",
		"type": "client"}), "Unknown component")
	assert_eq(sim.queue_action({"kind": "add_node", "node": "db2",
		"type": "db"}), "Only one primary database can take writes")
	assert_eq(sim.queue_action({"kind": "add_node", "node": "cache2",
		"type": "cache"}), "")
	assert_eq(sim.queue_action({"kind": "add_node", "node": "cache2",
		"type": "queue"}), "Node already exists")  # queued adds count too
	sim.step()
	assert_eq(sim.action_log.size(), 1, "only the accepted add is logged")
	assert_eq(str(sim.action_log[0][1]["node"]), "cache2")


func test_removing_a_booting_node_stops_its_cost() -> void:
	# AC3: removing the node while its first server boots stops the 40/600
	# burn from the removal tick; the cancelled op never double-refunds.
	var base := Simulator.new(_cache_design(), BILL_LEVEL, 12345)
	var sim := Simulator.new(_cache_design(), BILL_LEVEL, 12345)
	sim.queue_action({"kind": "add_node", "node": "cache2", "type": "cache",
		"props": {"size": "S"}})
	var b: Snapshot = base.step()
	var s: Snapshot = sim.step()  # tick 0: billed
	assert_almost_eq(b.cash - s.cash, 40.0 / 600.0, 0.0001)
	sim.queue_action({"kind": "remove", "node": "cache2"})
	b = base.step()
	s = sim.step()  # tick 1: remove applies, cost stops this tick
	assert_false(sim._design.nodes.has("cache2"))
	assert_true(sim.operations.is_empty(), "the booting op is cancelled")
	assert_almost_eq(b.cash - s.cash, 40.0 / 600.0, 0.0001,
		"no further burn after the removal")
