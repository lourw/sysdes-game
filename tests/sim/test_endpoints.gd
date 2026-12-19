extends GutTest


func test_expand_reads_fan_out() -> void:
	# AC3: 1,000 req/s with 3 reads per request is 3,000 reads/s.
	var got := Endpoints.expand([{"op": "read", "entity": "posts", "count": 3}], 1000.0)
	assert_eq(got, {"read": 3000.0})


func test_expand_all_docs_example() -> void:
	# docs/03 §2 endpoint example at 1,000 req/s total:
	# feed  0.70 * 1000 = 700 req/s * 3 reads  = 2100 reads/s
	# photo 0.05 * 1000 =  50 req/s * (1 write + 1 enqueue) = 50 write/s, 50 job/s
	# page  0.25 * 1000 = 250 req/s * 1 static = 250 static/s
	var endpoints := [
		{"name": "GET /feed", "share": 0.70, "work": [{"op": "read", "entity": "posts", "count": 3}]},
		{"name": "POST /photo", "share": 0.05, "work": [
			{"op": "write", "entity": "photos", "count": 1},
			{"op": "enqueue", "job": "thumbnail"},
		]},
		{"name": "page load", "share": 0.25, "work": [{"op": "static", "assets": 12, "kb": 80}]},
	]
	var got := Endpoints.expand_all(endpoints, 1000.0)
	assert_eq(got, {"read": 2100.0, "write": 50.0, "job": 50.0, "static": 250.0})
	var total: float = 0.0
	for rate: float in got.values():
		total += rate
	assert_eq(total, 2450.0)


func test_expand_default_count_is_one() -> void:
	var got := Endpoints.expand([{"op": "write"}], 40.0)
	assert_eq(got, {"write": 40.0})


func test_expand_unknown_op_skipped() -> void:
	var got := Endpoints.expand([{"op": "call", "service": "auth"}], 100.0)
	assert_eq(got, {})


func test_app_sends_each_class_to_its_component() -> void:
	# Item 104 regression: the App must route the work its level's
	# endpoints define, each class only to components that take it.
	# 100 req/s of the spec's two endpoints (0.9 share x 3 reads,
	# 0.1 share x (1 write + 1 enqueue)) is 270 reads/s + 10 writes/s
	# (= 30 write units) and 10 jobs/s: first tick app>db 300 units,
	# app>q 10 jobs, and the queue emits all 10 to the worker.
	var level := {
		"curve": [[0, 100.0], [300, 100.0]],
		"endpoints": [
			{"name": "GET /feed", "share": 0.9,
				"work": [{"op": "read", "entity": "posts", "count": 3}]},
			{"name": "POST /photo", "share": 0.1, "work": [
				{"op": "write", "entity": "photos", "count": 1},
				{"op": "enqueue", "job": "thumbnail"},
			]},
		],
	}
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("app", "app", {"size": "L"})  # mu 1500, unsaturated at 100
	d.add_node("db", "db", {"size": "L"})
	d.add_node("q", "queue")
	d.add_node("w", "worker")
	d.add_edge("client", "app")
	d.add_edge("app", "db")
	d.add_edge("app", "q")
	d.add_edge("q", "w")
	d.add_edge("w", "db")
	var sim := Simulator.new(d, level, 12345)
	var s: Snapshot = sim.step()
	assert_almost_eq(float(s.edges["app>db"]), 300.0, 0.0001,
		"270 reads + 10 writes x 3 units go to the DB")
	assert_almost_eq(float(s.edges["app>q"]), 10.0, 0.0001,
		"the 10 jobs/s go to the queue, not the DB")
	assert_almost_eq(float(s.edges["q>w"]), 10.0, 0.0001,
		"the queue emits the jobs on to the worker")
