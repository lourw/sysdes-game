extends GutTest

## ComponentSim contract + registry defaults (docs/03 §"How components
## interact"). Unknown types fall back to the base class with the db-like
## mu table from simulator.gd (M -> 1200.0 units/s).


func test_registry_unknown_type_uses_base_defaults() -> void:
	var c: ComponentSim = ComponentRegistry.create("nope", {"size": "M", "count": 2}, {})
	assert_not_null(c)
	assert_eq(c.model.mu, 1200.0, "unknown type falls back to db-like M mu")
	assert_eq(c.model.servers, 2, "count feeds NodeModel servers")
	assert_eq(c.base_latency, 0.01, "base latency fallback")
	assert_eq(c.monthly_cost, 0.0, "unknown types are free")
	assert_false(c.is_source(), "base class is not a source")
	assert_false(c.is_sink(), "base class is not a sink")
	assert_eq(c.edge_multiplier(c), 1.0, "edges pass rates through unchanged")


func test_base_model_step_hand_computed() -> void:
	# 2 servers * mu 1200 = 2400 capacity; 600 / 2400 = 0.25 rho,
	# well under capacity so throughput is the offered rate.
	var c: ComponentSim = ComponentRegistry.create("nope", {"size": "M", "count": 2}, {})
	var r: Dictionary = c.model.step(600.0)
	assert_almost_eq(r["rho"], 0.25, 1e-9)
	assert_almost_eq(r["throughput"], 600.0, 1e-9)


func test_client_component_via_registry() -> void:
	# simulator.gd: client mu INF / base 0 / cost 0; never the bottleneck.
	var level: Dictionary = {"curve": [[0, 400.0], [300, 400.0]]}
	var c: ComponentSim = ComponentRegistry.create("client", {}, level)
	assert_true(c.is_source(), "client is the traffic source")
	var traffic: Traffic = Traffic.new(level, 7)  # noise defaults to 0
	assert_almost_eq(c.source_rate(5, traffic), 400.0, 1e-9,
		"source_rate forwards to the level curve")
	assert_eq(c.model.mu, INF, "client has infinite capacity")
	assert_eq(c.base_latency, 0.0, "client adds no latency")
	assert_eq(c.monthly_cost, 0.0, "client is free")
	var r: Dictionary = c.model.step(400.0)
	assert_almost_eq(r["rho"], 0.0, 1e-9, "infinite capacity gives zero utilization")
	assert_almost_eq(r["throughput"], 400.0, 1e-9, "everything passes through")


func test_lb_component_via_registry() -> void:
	# simulator.gd: lb mu 50000 for any size / base 0.001 / cost 20.
	var c: ComponentSim = ComponentRegistry.create("lb", {"size": "L"}, {})
	assert_eq(c.model.mu, 50000.0, "lb mu ignores size")
	assert_eq(c.base_latency, 0.001, "lb base latency")
	assert_eq(c.monthly_cost, 20.0, "lb monthly cost")
	# Hand-computed: 1 server * 50000 capacity; 25000 / 50000 = 0.5 rho.
	var r: Dictionary = c.model.step(25000.0)
	assert_almost_eq(r["rho"], 0.5, 1e-9)


func test_app_component_via_registry() -> void:
	# simulator.gd: app mu S 300 / base 0.02 / cost S 50.
	var app: ComponentSim = ComponentRegistry.create(
		"app", {"size": "S"}, {"read_share": 0.9})
	assert_eq(app.model.mu, 300.0, "app S mu")
	assert_eq(app.base_latency, 0.02, "app base latency")
	assert_eq(app.monthly_cost, 50.0, "app S monthly cost")
	assert_false(app.is_source(), "app is not a source")
	assert_false(app.is_sink(), "app is not a sink")
	# amp = share + 3*(1-share) = 0.9 + 3*0.1 = 1.2 DB units per request.
	var db: ComponentSim = ComponentRegistry.create("db", {"size": "M"}, {})
	assert_almost_eq(app.edge_multiplier(db), 1.2, 1e-9,
		"app->db edge carries DB units")
	assert_eq(app.edge_multiplier(
		ComponentRegistry.create("lb", {}, {})), 1.0,
		"non-sink edges pass rates through unchanged")
	# read_share absent -> share 1.0 -> amp = 1.0 + 3*0 = 1.0.
	var plain: ComponentSim = ComponentRegistry.create("app", {"size": "S"}, {})
	assert_almost_eq(plain.edge_multiplier(db), 1.0, 1e-9,
		"no read_share means no amplification")


func test_app_load_hand_computed() -> void:
	# 1 server * mu 300; 400 / 300 rho > 1 (over capacity, saturates).
	var app: ComponentSim = ComponentRegistry.create(
		"app", {"size": "S"}, {"read_share": 0.9})
	var r: Dictionary = app.model.step(400.0)
	assert_almost_eq(r["rho"], 400.0 / 300.0, 1e-9)


func test_db_component_via_registry() -> void:
	# simulator.gd: db mu M 1200 / base 0.01 / cost M 300; db completes requests.
	var db: ComponentSim = ComponentRegistry.create("db", {"size": "M"}, {})
	assert_eq(db.model.mu, 1200.0, "db M mu")
	assert_eq(db.base_latency, 0.01, "db base latency")
	assert_eq(db.monthly_cost, 300.0, "db M monthly cost")
	assert_true(db.is_sink(), "db is a sink")
	# replica has its own ReplicaSim subclass with the same tables as db.
	var replica: ComponentSim = ComponentRegistry.create("replica", {"size": "S"}, {})
	assert_true(replica is ReplicaSim, "replica is a ReplicaSim")
	assert_true(replica.is_sink(), "replica is a sink")
	assert_eq(replica.model.mu, 500.0, "replica S mu from db table")


func test_replica_crash_zeroes_capacity() -> void:
	# Crash like any server pool (docs/03 §7): crash() only sets the flag —
	# the pool is never edited for a crash — and the simulator turns the
	# flag into capacity 0, whose drops come from NodeModel's capacity-0
	# branch (node_model.gd:23-32).
	var r := ReplicaSim.new({"size": "S"}, {})
	var before: Dictionary = r.model.step(100.0)
	assert_eq(before["dropped"], 0.0, "healthy replica drops nothing")
	r.crash()
	assert_true(r.crashed, "crash sets the crashed flag")
	assert_eq(r.model.servers, 1, "a crash never changes the pool")
	r.model.capacity_scale = 0.0  # what Simulator.step does for a crashed node
	var after: Dictionary = r.model.step(100.0)
	assert_eq(after["dropped"], 100.0, "crashed replica drops everything")
	assert_eq(after["throughput"], 0.0, "crashed replica has no throughput")
