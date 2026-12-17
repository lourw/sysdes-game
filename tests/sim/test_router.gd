extends GutTest


func test_accepts_membership() -> void:
	# AC1: acceptance per the component table (docs/03 "Accepts" column).
	assert_true(Router.accepts("replica", "read"))
	assert_false(Router.accepts("replica", "write"))
	assert_false(Router.accepts("client", "api"))
	assert_true(Router.accepts("lb", "job"))


func test_accepts_unknown_type_is_false() -> void:
	assert_false(Router.accepts("quantum", "read"))


func test_targets_replica_outranks_db() -> void:
	# Rule 2 no-cache: Read Replica -> DB Primary, replica wins.
	var got := Router.targets("read", {"db": "db", "rep0": "replica"})
	assert_eq(got, ["rep0"])


func test_targets_replica_never_takes_writes() -> void:
	var got := Router.targets("write", {"rep0": "replica", "db": "db"})
	assert_eq(got, ["db"])


func test_targets_nowhere_to_go() -> void:
	# Only a replica downstream: writes have no accepting node.
	assert_eq(Router.targets("write", {"rep0": "replica"}), [])


func test_targets_lb_outranks_app_for_api() -> void:
	# Rule 1: LB -> App, LB wins when both accept.
	var got := Router.targets("api", {"app0": "app", "lb0": "lb"})
	assert_eq(got, ["lb0"])


func test_targets_accepts_all_fallback() -> void:
	# App accepts "read" but is not in the chain: used only when no
	# chain type is present, so lb -> app forwarding of reads works.
	assert_eq(Router.targets("read", {"app0": "app"}), ["app0"])


func test_targets_static_to_app() -> void:
	# Rule 5: no CDN type exists yet, so static goes to the App.
	assert_eq(Router.targets("static", {"app0": "app"}), ["app0"])


func test_targets_input_order_inside_tier() -> void:
	var got := Router.targets("read", {"r1": "replica", "r2": "replica"})
	assert_eq(got, ["r1", "r2"])


func test_split_evenly_across_healthy() -> void:
	# AC2: three healthy replicas share evenly, 1/3 each.
	var got := Router.split(["a", "b", "c"], {})
	assert_almost_eq(got["a"], 1.0 / 3.0, 0.0001)
	assert_almost_eq(got["b"], 1.0 / 3.0, 0.0001)
	assert_almost_eq(got["c"], 1.0 / 3.0, 0.0001)


func test_split_skips_unhealthy() -> void:
	# Rule 6: split evenly across the healthy ones only.
	var got := Router.split(["a", "b", "c"], {"c": false})
	assert_almost_eq(got["a"], 0.5, 0.0001)
	assert_almost_eq(got["b"], 0.5, 0.0001)
	assert_true("c" not in got)


func test_split_all_unhealthy_is_empty() -> void:
	assert_eq(Router.split(["a"], {"a": false}), {})
	assert_eq(Router.split([], {}), {})


func test_route_priority_then_split() -> void:
	# Priority picks the tier (replicas), split divides it evenly; db absent.
	var got := Router.route("read", {"r1": "replica", "r2": "replica", "db": "db"}, {})
	assert_almost_eq(got["r1"], 0.5, 0.0001)
	assert_almost_eq(got["r2"], 0.5, 0.0001)
	assert_true("db" not in got)


func test_route_unroutable_is_empty() -> void:
	# Writes have no accepting node: no shares at all.
	assert_eq(Router.route("write", {"rep0": "replica"}, {}), {})


func test_unroutable_lists_classes_with_no_target() -> void:
	# AC3: only "read" has an accepting downstream; the rest are listed
	# in input order.
	assert_eq(
		Router.unroutable(["api", "read", "write", "job"], {"rep0": "replica"}),
		["api", "write", "job"])
