extends GutTest


func _linear() -> Design:
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("lb", "lb")
	d.add_node("app", "app")
	d.add_edge("client", "lb")
	d.add_edge("lb", "app")
	return d


func test_cycle_is_refused() -> void:
	var d := _linear()
	var reason: String = d.add_edge("app", "client")
	assert_ne(reason, "", "closing a cycle must be refused")
	assert_eq(d.edges.size(), 2, "refused edge must not be stored")
	# A diamond is fine, its closing reverse edge is not.
	d.add_node("db", "db")
	assert_eq(d.add_edge("app", "db"), "")
	assert_ne(d.add_edge("db", "lb"), "")


func test_duplicate_and_unknown_edges_are_refused() -> void:
	var d := _linear()
	assert_ne(d.add_edge("client", "lb"), "", "duplicate edge refused")
	assert_ne(d.add_edge("client", "ghost"), "", "unknown target refused")
	assert_ne(d.add_edge("ghost", "client"), "", "unknown source refused")
	assert_ne(d.add_edge("client", "client"), "", "self-loop refused")
	assert_eq(d.edges.size(), 2)


func test_version_tracks_graph_changes() -> void:
	var d := Design.new()
	assert_eq(d.version, 0, "fresh design is version 0")
	d.add_node("client", "client")
	assert_eq(d.version, 1, "add_node bumps the version")
	d.add_node("db", "db")
	assert_eq(d.version, 2, "second add_node bumps again")
	assert_eq(d.add_edge("client", "db"), "")
	assert_eq(d.version, 3, "successful add_edge bumps the version")
	d.remove_edge("client", "db")
	assert_eq(d.version, 4, "remove_edge bumps the version")
	d.remove_node("db")
	assert_eq(d.version, 5, "remove_node bumps the version")


func test_refused_ops_leave_version_unchanged() -> void:
	var d := _linear()
	var before: int = d.version
	assert_ne(d.add_edge("client", "lb"), "", "duplicate edge refused")
	assert_ne(d.add_edge("client", "client"), "", "self-loop refused")
	assert_ne(d.add_edge("client", "ghost"), "", "unknown node refused")
	assert_ne(d.add_edge("app", "client"), "", "cycle refused")
	d.remove_edge("nope", "x")
	assert_eq(d.version, before, "refused ops never bump the version")


func test_topo_order_respects_edges() -> void:
	var d := _linear()
	d.add_node("db", "db")
	d.add_edge("app", "db")
	d.add_edge("lb", "db")
	var order: Array[String] = d.topo_order()
	assert_eq(order.size(), 4)
	var pos := {}
	for i in order.size():
		pos[order[i]] = i
	assert_lt(int(pos["client"]), int(pos["lb"]))
	assert_lt(int(pos["lb"]), int(pos["app"]))
	assert_lt(int(pos["app"]), int(pos["db"]))
	assert_eq(order, d.topo_order(), "topo_order is the same on every call")
	assert_eq(order, ["client", "lb", "app", "db"], "ties broken by insertion order")


func test_json_round_trip() -> void:
	var d := _linear()
	d.add_node("db", "db", {"size": "M", "count": 3,
		"config": {"engine": "pg"}, "position": [1.0, 2.0]})
	d.add_edge("app", "db")
	var parsed: Variant = JSON.parse_string(JSON.stringify(d.to_dict()))
	var d2 := Design.from_dict(parsed)
	assert_eq(d2.to_dict(), d.to_dict(), "design survives JSON round trip")
	assert_true(typeof(d2.nodes["db"]["count"]) == TYPE_INT, "count cast back to int")
	assert_eq(int(d2.to_dict()["version"]), 1)


func test_duplicate_is_independent() -> void:
	var d := _linear()
	var copy := d.duplicate_design()
	copy.add_node("db", "db")
	copy.nodes["app"]["count"] = 5
	copy.edges.append(["app", "db"])
	assert_eq(d.nodes.size(), 3, "original keeps its nodes")
	assert_eq(int(d.nodes["app"]["count"]), 1, "original keeps its counts")
	assert_eq(d.edges.size(), 2, "original keeps its edges")
	d.nodes["lb"]["count"] = 9
	assert_eq(int(copy.nodes["lb"]["count"]), 1, "copy keeps its own counts")


func test_neighbors_follow_every_edit() -> void:
	var d := _linear()  # client -> lb -> app
	assert_eq(d.downstream("client"), ["lb"], "cached downstream before edits")
	assert_eq(d.upstream("lb"), ["client"], "cached upstream before edits")
	d.add_node("db", "db")
	assert_eq(d.add_edge("app", "db"), "")
	assert_eq(d.downstream("app"), ["db"], "add_edge shows in downstream")
	assert_eq(d.upstream("db"), ["app"], "add_edge shows in upstream")
	d.remove_edge("client", "lb")
	assert_eq(d.downstream("client"), [], "remove_edge clears downstream")
	assert_eq(d.upstream("lb"), [], "remove_edge clears upstream")
	d.remove_node("db")
	assert_eq(d.downstream("app"), [], "remove_node clears downstream")
	assert_eq(d.upstream("db"), [], "removed id reads empty upstream")
	d.clear()
	assert_eq(d.nodes.size(), 0, "clear empties nodes")
	assert_eq(d.edges.size(), 0, "clear empties edges")
	assert_eq(d.downstream("lb"), [], "clear empties downstream")
	assert_eq(d.upstream("app"), [], "clear empties upstream")
	var parsed: Variant = JSON.parse_string(JSON.stringify(_linear().to_dict()))
	var d2 := Design.from_dict(parsed)
	assert_eq(d2.downstream("client"), ["lb"], "from_dict fills downstream")
	assert_eq(d2.upstream("app"), ["lb"], "from_dict fills upstream")
	assert_eq(d2.downstream("ghost"), [], "unknown id reads empty downstream")
	assert_eq(d2.upstream("ghost"), [], "unknown id reads empty upstream")


func test_refused_cycle_leaves_neighbors_alone() -> void:
	var d := _linear()
	var down_before: Array[String] = d.downstream("client")
	var up_before: Array[String] = d.upstream("app")
	var reason: String = d.add_edge("app", "client")
	assert_ne(reason, "", "closing a cycle must be refused")
	assert_eq(d.downstream("client"), down_before,
			"refused cycle must not change downstream")
	assert_eq(d.upstream("app"), up_before,
			"refused cycle must not change upstream")
	assert_eq(d.downstream("app"), [], "no edge leaked into downstream of app")
	assert_eq(d.upstream("client"), [], "no edge leaked into upstream of client")


func test_second_primary_is_refused() -> void:
	var d := _linear()
	d.add_node("app2", "app")
	d.add_node("db", "db")
	d.add_node("db2", "db")
	d.add_edge("lb", "app2")
	# One primary, shared by two apps, is fine.
	assert_eq(d.add_edge("app", "db"), "", "first db accepts a wire")
	assert_eq(d.add_edge("app2", "db"), "", "another app can share the primary")
	# A second primary is refused, from any app server.
	var reason: String = d.add_edge("app", "db2")
	assert_eq(reason, "Only one primary database can take writes")
	reason = d.add_edge("app2", "db2")
	assert_eq(reason, "Only one primary database can take writes")
	assert_eq(d.edges.size(), 5, "refused wires must not be stored")
	# After the primary is gone, another db can take writes.
	d.remove_node("db")
	assert_eq(d.add_edge("app", "db2"), "", "db2 becomes primary after db is deleted")
	# And once unwired, a fresh db can be wired too.
	d.remove_edge("app", "db2")
	d.add_node("db3", "db")
	assert_eq(d.add_edge("app", "db3"), "", "db3 can be wired once db2 is unwired")
