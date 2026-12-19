extends GutTest

## Backward pass (docs/03 §"Latency flows backward"): response_time = own
## latency + traffic-weighted downstream response_time; error_rate = own
## errors (drops + unroutable throughput) + propagated errors, over rate.
## Own latencies are read from the same snapshot; those numbers are pinned
## by test_simulator.gd.

const LEVEL := {"curve": [[0, 400.0], [300, 400.0]], "read_share": 0.9}
const LEVEL_100 := {"curve": [[0, 100.0], [300, 100.0]], "read_share": 0.9}


func _chain() -> Design:
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("app", "app", {"size": "S"})
	d.add_node("db", "db", {"size": "M"})
	d.add_edge("client", "app")
	d.add_edge("app", "db")
	return d


func test_chain_response_times_add_up() -> void:
	var sim := Simulator.new(_chain(), LEVEL, 12345)
	var s: Snapshot = sim.step()
	var lat_db: float = float(s.nodes["db"]["latency"])
	var lat_app: float = float(s.nodes["app"]["latency"])
	# db is the sink: own latency only.
	assert_almost_eq(float(s.nodes["db"]["response_time"]), lat_db, 0.0001)
	# app has one downstream (weight 1): own latency + db's response time.
	assert_almost_eq(float(s.nodes["app"]["response_time"]), lat_app + lat_db, 0.0001)
	# client adds its own 0 latency: sees the full sum.
	assert_almost_eq(float(s.nodes["client"]["response_time"]), lat_app + lat_db, 0.0001)


func test_weighted_average_of_downstreams() -> void:
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("app", "app", {"size": "S"})
	d.add_node("db", "db", {"size": "M"})
	d.add_node("replica", "replica", {"size": "M"})
	d.add_edge("client", "app")
	d.add_edge("app", "db")
	d.add_edge("app", "replica")
	var sim := Simulator.new(d, LEVEL, 12345)
	var s: Snapshot = sim.step()
	# Tick 0: app S pushes 300 (saturated); with read_share 0.9 the read
	# units (0.9) route to the replica and the write units (3 × 0.1) stay
	# on the primary: app>db 90, app>replica 270. The uneven loads make
	# r_db != r_replica, so the traffic-weighted average is pinned by the
	# edge rates themselves.
	assert_almost_eq(float(s.edges["app>db"]), 90.0, 0.0001)
	assert_almost_eq(float(s.edges["app>replica"]), 270.0, 0.0001)
	var r_db: float = float(s.nodes["db"]["response_time"])
	var r_rep: float = float(s.nodes["replica"]["response_time"])
	var expected: float = float(s.nodes["app"]["latency"]) \
		+ (90.0 * r_db + 270.0 * r_rep) / 360.0
	assert_almost_eq(float(s.nodes["app"]["response_time"]), expected, 0.0001)


func test_cdn_hits_skip_the_origin() -> void:
	# Absorbed requests (CDN edge hits, docs/03 §3 Cache row) never touch
	# downstream, so they count as zero downstream time: the client must
	# see only the 5% of the CDN's throughput that pays the origin.
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("cdn", "cdn")
	d.add_node("app", "app", {"size": "S"})
	d.add_node("db", "db", {"size": "S"})
	d.add_edge("client", "cdn")
	d.add_edge("cdn", "app")
	d.add_edge("app", "db")
	var sim := Simulator.new(d, LEVEL_100, 12345)
	var s: Snapshot = sim.step()
	# cdn>app carries 5 of the CDN's 100 req/s; app>db carries DB units,
	# so the App's own average is unchanged (wsum still wins there).
	var app_resp: float = float(s.nodes["app"]["response_time"])
	var expected: float = float(s.nodes["cdn"]["latency"]) + 0.05 * app_resp
	assert_almost_eq(float(s.nodes["client"]["response_time"]), expected, 0.0001)


func test_unroutable_traffic_is_error() -> void:
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("app", "app", {"size": "S"})
	d.add_edge("client", "app")
	var sim := Simulator.new(d, LEVEL_100, 12345)
	var s: Snapshot = sim.step()
	# app has no downstream and is not a sink: its whole 100 req/s is errors,
	# and the client propagates them at weight 1.
	assert_almost_eq(float(s.nodes["app"]["error_rate"]), 1.0, 0.0001)
	assert_almost_eq(float(s.nodes["client"]["error_rate"]), 1.0, 0.0001)


func test_writes_without_a_db_are_errors() -> void:
	# Regression (docs/03 §3 line 119): a replica accepts reads only, so
	# the 10% writes of a read_share 0.9 level have nowhere to go. They
	# must count as errors on the App, propagate to the client and show
	# up in the run error rate — 10 of 100 req/s.
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("app", "app", {"size": "S"})
	d.add_node("replica", "replica", {"size": "M"})
	d.add_edge("client", "app")
	d.add_edge("app", "replica")
	var sim := Simulator.new(d, LEVEL_100, 12345)
	var s: Snapshot = sim.step()
	assert_almost_eq(float(s.nodes["app"]["error_rate"]), 0.1, 0.0001)
	assert_almost_eq(float(s.nodes["client"]["error_rate"]), 0.1, 0.0001)
	assert_almost_eq(float(s.error_rate), 0.1, 0.0001)


func test_jobs_without_a_queue_are_errors() -> void:
	# Endpoints: 90% read; 10% write + enqueue. The App is wired to a DB
	# (read and write covered) but nothing accepts jobs: that 10% of
	# requests errors on the App and in the run.
	var level := {
		"curve": [[0, 100.0], [300, 100.0]],
		"read_share": 0.9,
		"endpoints": [
			{"name": "read", "share": 0.9, "work": [{"op": "read"}]},
			{"name": "mutate", "share": 0.1,
				"work": [{"op": "write"}, {"op": "enqueue"}]},
		],
	}
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("app", "app", {"size": "S"})
	d.add_node("db", "db", {"size": "M"})
	d.add_edge("client", "app")
	d.add_edge("app", "db")
	var sim := Simulator.new(d, level, 12345)
	var s: Snapshot = sim.step()
	assert_almost_eq(float(s.nodes["app"]["error_rate"]), 0.1, 0.0001)
	assert_almost_eq(float(s.error_rate), 0.1, 0.0001)


func test_stable_chain_has_no_errors() -> void:
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("lb", "lb")
	d.add_node("app", "app", {"size": "S"})
	d.add_node("db", "db", {"size": "M"})
	d.add_edge("client", "lb")
	d.add_edge("lb", "app")
	d.add_edge("app", "db")
	var sim := Simulator.new(d, LEVEL_100, 12345)
	var s: Snapshot = sim.step()
	for id in ["client", "lb", "app", "db"]:
		assert_almost_eq(float(s.nodes[id]["error_rate"]), 0.0, 0.0001)
