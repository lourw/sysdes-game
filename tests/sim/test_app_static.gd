extends GutTest
## AC2 (item 019): without a CDN the App serves static itself. `static`
## is absent from forward_classes() (docs/03:224), and the tick loop
## charges every inbound req/s to the node model, so the App's capacity
## carries the static load. Routing itself is covered by
## test_router.test_targets_static_to_app; this locks the capacity half.


func test_app_absorbs_static() -> void:
	var app: ComponentSim = ComponentRegistry.create("app", {"size": "M"}, {})
	# The absence IS the serve-it-itself rule: static is absorbed, not
	# forwarded, so it never appears in the App's routed classes.
	assert_false("static" in app.forward_classes(), "static is absorbed, not forwarded")
	assert_eq(app.forward_classes(), ["api", "read", "write", "job"],
		"App forwards exactly the non-static classes")


func test_static_loads_app_capacity() -> void:
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("app", "app", {"size": "S"})  # mu 300
	d.add_node("db", "db", {"size": "M"})
	d.add_edge("client", "app")
	d.add_edge("app", "db")
	# The db gives the App's forwarded classes a sink: a terminal App
	# counts its whole throughput as unroutable (simulator.gd:129-131),
	# which would flood error_rate with api/read/write/job, not static.
	var level := {"curve": [[0, 400.0], [300, 400.0]], "read_share": 1.0}
	var sim := Simulator.new(d, level, 12345)
	sim.step()
	var s: Snapshot = sim.step()
	# 400 req/s land on the 300 req/s App: its capacity is charged with
	# the whole load, static included (served, not routed on).
	assert_almost_eq(float(s.nodes["app"]["rho"]), 400.0 / 300.0, 0.0001,
		"static load charges the App's capacity")
	var app: Dictionary = s.nodes["app"]
	assert_true(not app.has("unroutable") or not (app["unroutable"] as Array).has("static"),
		"static is served, not unroutable")
	assert_eq(float(s.error_rate), 0.0, "nothing drops or errors below saturation limits")
