extends GutTest

## CdnSim (docs/03 §5 CDN row, §3 rule 5, §9): edge tier that absorbs a
## fixed 95% of static requests at ~10 ms and forwards the 5% misses to
## its origin (its downstream App). mu effectively unlimited.


func test_cdn_tables_and_relay() -> void:
	# docs/03 CDN row: ~95% hit, ~10 ms; billing is per GB (later task).
	var c: ComponentSim = ComponentRegistry.create("cdn", {}, {})
	assert_eq(c.base_latency, 0.01, "cdn base latency 10 ms")
	assert_eq(c.monthly_cost, 0.0, "cdn monthly cost 0 (per-GB billing later)")
	assert_false(c.is_sink(), "cdn relays misses to the origin")
	assert_eq(c.hit_rate(), 0.95, "default hit rate 95%")
	# 1.0 - 0.95 is not the float literal 0.05, so compare with a tolerance.
	assert_almost_eq(c.miss_fraction(), 0.05, 1e-12, "miss fraction 5%")
	assert_true(Router.accepts("cdn", "static"), "cdn takes static")
	assert_false(Router.accepts("cdn", "api"), "cdn takes nothing else")
	# Rule 5: static prefers the cdn over the app when both are downstream.
	assert_eq(
		Router.targets("static", {"cdn0": "cdn", "app0": "app"}),
		["cdn0"],
		"cdn outranks app for static"
	)


func test_cdn_forwards_misses_to_origin() -> void:
	# client -> cdn -> app -> db. Flat 1000 req/s, no noise -> exact numbers.
	# The db sink keeps the origin's throughput from counting as unroutable
	# errors: a terminal non-sink's whole throughput is an error
	# (simulator.gd:129-131).
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("cdn", "cdn")
	d.add_node("app", "app", {"size": "M"})
	d.add_node("db", "db", {"size": "M"})
	d.add_edge("client", "cdn")
	d.add_edge("cdn", "app")
	d.add_edge("app", "db")
	var level := {"curve": [[0, 1000.0], [300, 1000.0]], "read_share": 1.0}
	var sim := Simulator.new(d, level, 12345)
	var s: Snapshot = sim.step()
	assert_almost_eq(float(s.edges["client>cdn"]), 1000.0, 0.0001, "all static hits the edge")
	# AC1: 5% of static reaches the origin...
	assert_almost_eq(float(s.edges["cdn>app"]), 50.0, 0.0001, "5%% reaches the origin")
	# ...and 95% returns at the edge.
	assert_almost_eq(1000.0 - float(s.edges["cdn>app"]), 950.0, 0.0001, "95%% absorbed at the edge")
	assert_almost_eq(float(s.nodes["cdn"]["latency"]), 0.01, 0.0001, "edge returns at ~10 ms")
	assert_eq(float(s.error_rate), 0.0, "served requests never error")


func test_cdn_gets_only_static_traffic() -> void:
	# item 106: a CDN wired beside an App gets exactly the level's static
	# requests; everything else goes past it. 100 req/s, 25% static + 75%
	# one-read: the edge takes 25, the App 75, and the edge forwards its
	# 5% misses (1.25) on to the origin.
	var level := {
		"curve": [[0, 100.0], [300, 100.0]],
		"endpoints": [
			{"name": "asset", "share": 0.25, "work": [{"op": "static"}]},
			{"name": "read", "share": 0.75, "work": [{"op": "read"}]},
		],
	}
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("cdn", "cdn")
	d.add_node("app", "app", {"size": "M"})
	d.add_node("db", "db", {"size": "M"})
	d.add_edge("client", "cdn")
	d.add_edge("client", "app")
	d.add_edge("cdn", "app")
	d.add_edge("app", "db")
	var sim := Simulator.new(d, level, 12345)
	var s: Snapshot = sim.step()
	assert_almost_eq(float(s.edges["client>cdn"]), 25.0, 0.0001, "static goes to the edge")
	assert_almost_eq(float(s.edges["client>app"]), 75.0, 0.0001, "api traffic goes past the cdn")
	assert_almost_eq(float(s.edges["cdn>app"]), 1.25, 0.0001, "edge forwards 5% misses")


func test_cdn_is_idle_without_static_endpoints() -> void:
	# item 106: a level whose endpoints have no static work sends nothing
	# to a wired CDN: static_fraction is 0.0, so the edge stays idle and
	# all traffic goes to the App.
	var level := {
		"curve": [[0, 100.0], [300, 100.0]],
		"endpoints": [
			{"name": "read", "share": 1.0, "work": [{"op": "read"}]},
		],
	}
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("cdn", "cdn")
	d.add_node("app", "app", {"size": "M"})
	d.add_node("db", "db", {"size": "M"})
	d.add_edge("client", "cdn")
	d.add_edge("client", "app")
	d.add_edge("cdn", "app")
	d.add_edge("app", "db")
	var sim := Simulator.new(d, level, 12345)
	var s: Snapshot = sim.step()
	assert_almost_eq(float(s.edges["client>cdn"]), 0.0, 0.0001, "no static: the edge is idle")
	assert_almost_eq(float(s.edges["client>app"]), 100.0, 0.0001, "all traffic goes to the app")


func test_cdn_without_origin_is_unroutable() -> void:
	# client -> cdn only: forwarded static has nowhere to go (docs/03:120).
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("cdn", "cdn")
	d.add_edge("client", "cdn")
	var level := {"curve": [[0, 1000.0], [300, 1000.0]], "read_share": 1.0}
	var sim := Simulator.new(d, level, 12345)
	var s: Snapshot = sim.step()
	assert_eq(s.nodes["cdn"]["unroutable"], ["static"], "static has nowhere to go")
	assert_eq(float(s.error_rate), 1.0, "all forwarded throughput fails")
