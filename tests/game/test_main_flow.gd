extends GutTest
## Main flow: Launch stays disabled until the design has a Client→DB path,
## a finished run lands on the result panel (verdict, reason, cash), and
## Retry returns to the build screen with the player's design kept.

const PlayerInput := preload("res://tests/helpers/player_input.gd")


func _main() -> Main:
	var scene := load("res://game/main.tscn") as PackedScene
	var m := scene.instantiate() as Main
	add_child_autofree(m)
	return m


func _graph(m: Main) -> GraphEdit:
	return m.get_node("BuildView/Layout/Graph") as GraphEdit


## GUT's own run panel sits on CanvasLayer 128 and swallows real clicks
## over the game's top-right corner (Launch) and screen center (Retry).
func _hide_gut_panel() -> void:
	var panel := get_tree().root.find_child("GutScene", true, false)
	if panel != null:
		panel.visible = false


## Launch lives in the canvas toolbar after the move, so look it up
## through the field, not a node path.
func _launch(m: Main) -> Button:
	return m._launch


func _result(m: Main) -> Control:
	return m.get_node("Result") as Control


func _box(m: Main, name: String) -> Control:
	return m.get_node("Result/Panel/Box/" + name) as Control


## Client (placed at start) -> db, wired like the GraphEdit would.
func _wire_client_to_db(m: Main) -> void:
	m._build.add_component("db")
	_graph(m).connection_request.emit(&"client_1", 0, &"db_1", 0)


## Shorten the level and launch; 4x so the pump finishes in a few frames.
func _start_run(m: Main) -> void:
	m.level["length"] = 3
	_launch(m).pressed.emit()
	(m._run.get_node("Controls/Speed4x") as Button).pressed.emit()


func test_launch_needs_a_complete_path() -> void:
	var m := _main()
	assert_eq(m.state, "build", "the game opens on the build screen")
	assert_eq(m._build.design.nodes.size(), 1, "a client is placed from the start")
	assert_eq(str(m._build.design.nodes["client_1"]["type"]), "client")
	assert_true(_launch(m).disabled, "Launch is disabled with a lone client")
	m._build.add_component("db")
	assert_true(_launch(m).disabled, "an unconnected db is not a path")
	m._build.add_component("app")
	_graph(m).connection_request.emit(&"client_1", 0, &"app_1", 0)
	assert_true(_launch(m).disabled, "client -> app without a db is not a path")
	_wire_client_to_db(m)
	assert_false(_launch(m).disabled, "a Client->DB path opens Launch")


## The path check looks at every client and every db, not just the first
## of each type: wiring the second db (or from the second client) opens too.
func test_launch_checks_every_client_and_db() -> void:
	var m := _main()
	m._build.add_component("db")  # db_1 stays unconnected
	m._build.add_component("db")  # db_2 is the one we wire
	_graph(m).connection_request.emit(&"client_1", 0, &"db_2", 0)
	assert_false(_launch(m).disabled, "a path to the second db opens Launch")
	_graph(m).disconnection_request.emit(&"client_1", 0, &"db_2", 0)
	assert_true(_launch(m).disabled, "cutting the only path closes Launch again")
	m._build.add_component("client")  # client_2; client_1 stays unwired
	_graph(m).connection_request.emit(&"client_2", 0, &"db_1", 0)
	assert_false(_launch(m).disabled, "a path from the second client opens Launch")


func test_run_ends_in_result() -> void:
	var m := _main()
	m._build.add_component("app")
	m._build.add_component("db")
	_graph(m).connection_request.emit(&"client_1", 0, &"app_1", 0)
	_graph(m).connection_request.emit(&"app_1", 0, &"db_1", 0)
	assert_false(_launch(m).disabled)
	_start_run(m)
	assert_eq(m.state, "run", "Launch switches to the run screen")
	assert_true(m._build.visible, "the canvas stays visible during the run")
	for id in m._build.design.nodes:
		assert_not_null(m._build.component(str(id)),
			"the canvas still shows %s from the design" % str(id))
	for i in 50:
		if m.state == "result":
			break
		await get_tree().process_frame
	assert_eq(m.state, "result", "the finished run lands on the result screen")
	assert_true(m._build.visible, "the canvas stays visible in the result")
	for id in m._build.design.nodes:
		assert_not_null(
			m._build.component(str(id)).get_node_or_null("Metrics") as Label,
			"%s shows its metrics on the canvas at the end" % str(id))
	assert_true(_result(m).visible, "the result panel shows")
	assert_true((_box(m, "Verdict") as Label).text in ["Pass", "Fail"],
		"the panel shows pass or fail")
	assert_ne((_box(m, "Reason") as Label).text, "", "the panel shows the reason")
	assert_string_contains((_box(m, "Cash") as Label).text, "$")


## During a run, the app node offers "+ server"; clicking it queues add_app
## on the simulator and the node shows the boot countdown from the snapshot.
func test_add_server_queues_action_and_shows_countdown() -> void:
	var m := _main()
	m._build.add_component("app")
	m._build.add_component("db")
	_graph(m).connection_request.emit(&"client_1", 0, &"app_1", 0)
	_graph(m).connection_request.emit(&"app_1", 0, &"db_1", 0)
	_start_run(m)
	assert_eq(m.state, "run")
	_graph(m).connection_request.emit(&"client_1", 0, &"db_1", 0)
	assert_eq(m._build.design.edges.size(), 2,
		"the graph is not editable while the run is live")
	var w: ComponentNode = m._build.component("app_1")
	var btn: Button = w.get_node("CountRow/AddServer") as Button
	assert_not_null(btn, "the app node offers + server during a run")
	btn.pressed.emit()
	var log: Array = m._run._sim.action_log
	for i in 50:
		if not log.is_empty():
			break
		await get_tree().process_frame
	assert_eq(log.size(), 1, "the click queued exactly one action")
	assert_eq(str(log[0][1]["kind"]), "add_app", "the queued action is add_app")
	assert_eq(str(log[0][1]["node"]), "app_1", "it names the app node")
	var label: Label = w.get_node("Metrics") as Label
	assert_not_null(label, "the node shows its run metrics")
	assert_string_contains(label.text, "booting ",
		"the node shows the boot countdown")
	assert_gt(label.text.length(), ("booting " as String).length(),
		"the countdown shows the remaining seconds")


func test_retry_keeps_the_design() -> void:
	var m := _main()
	_wire_client_to_db(m)
	_start_run(m)
	for i in 50:
		if m.state == "result":
			break
		await get_tree().process_frame
	assert_eq(m.state, "result")
	(_box(m, "Retry") as Button).pressed.emit()
	assert_eq(m.state, "build", "Retry returns to the build screen")
	assert_eq(m._build.design.nodes.size(), 2, "the design keeps both nodes")
	assert_eq(m._build.design.edges.size(), 1, "the design keeps the wire")
	await get_tree().process_frame
	assert_eq(_graph(m).get_children().filter(
		func(c: Node) -> bool: return c is ComponentNode).size(), 2,
		"both component nodes are still drawn")
	assert_eq(_graph(m).get_connection_list().size(), 1,
		"the wire is still drawn on the canvas")
	assert_false(_launch(m).disabled, "Launch stays enabled with the design kept")
	assert_false(_result(m).visible, "the result panel is hidden")


## Launch sits at the end of the canvas toolbar behind a separator, explains
## itself while disabled, and a real click on it starts the run.
func test_launch_sits_in_the_canvas_toolbar() -> void:
	var m := _main()
	_hide_gut_panel()
	await wait_process_frames(2)
	var toolbar := _graph(m).get_menu_hbox()
	var kids: Array = toolbar.get_children()
	assert_eq(kids.back(), m._launch, "Launch is the last item in the toolbar")
	assert_true(kids[kids.size() - 2] is VSeparator,
		"a separator divides the toolbar icons from Launch")
	assert_true(m._launch.disabled, "Launch starts disabled")
	assert_eq(m._launch.tooltip_text, "Connect a client to a db to launch",
		"a disabled Launch explains why on hover")
	_wire_client_to_db(m)
	assert_false(m._launch.disabled, "a client -> db wire enables Launch")
	assert_eq(m._launch.tooltip_text, "", "an enabled Launch has no tooltip")
	await wait_process_frames(2)
	PlayerInput.click_control(m._launch)
	assert_eq(m.state, "run", "a real click on Launch starts the run")
	assert_false(m._launch.is_visible_in_tree(), "Launch hides during a run")


## Dots ride the drawn, curved wires even after the player pans, zooms or
## moves a node, and no run UI overlaps: the HUD clears the canvas toolbar
## and the speed buttons, and app_1 and db_1 stacked by the palette stay
## clear of each other while showing metrics.
func test_run_follows_the_canvas() -> void:
	var m := _main()
	_hide_gut_panel()
	await wait_process_frames(2)
	var graph := _graph(m)
	m._build.add_component("app")
	m._build.add_component("db")
	await wait_process_frames(2)
	var client := graph.get_node("client_1") as ComponentNode
	var app := graph.get_node("app_1") as ComponentNode
	var db := graph.get_node("db_1") as ComponentNode
	PlayerInput.drag(get_viewport(),
		client.global_position + client.get_output_port_position(0),
		app.global_position + app.get_input_port_position(0))
	await wait_process_frames(2)
	PlayerInput.drag(get_viewport(),
		app.global_position + app.get_output_port_position(0),
		db.global_position + db.get_input_port_position(0))
	await wait_process_frames(2)
	assert_eq(graph.get_connection_list().size(), 2, "the drags wired the path")
	m.level["length"] = 1000
	PlayerInput.click_control(m._launch)
	assert_eq(m.state, "run", "a real click on Launch starts the run")
	await wait_seconds(0.5)
	var app_metrics := app.get_node_or_null("Metrics") as Label
	var db_metrics := db.get_node_or_null("Metrics") as Label
	assert_true(app_metrics != null and app_metrics.visible,
		"app_1 shows its metrics")
	assert_true(db_metrics != null and db_metrics.visible,
		"db_1 shows its metrics")
	assert_false(app.get_global_rect().intersects(db.get_global_rect()),
		"app_1 and db_1 do not cover each other while showing metrics")
	# The player moves a node, then pans and zooms; the dots keep riding.
	app.position_offset = Vector2(500, 120)
	graph.zoom = 1.5
	graph.scroll_offset = Vector2(40, 30)
	await wait_process_frames(3)
	var dots: DotLayer = m._run.get_node_or_null("Clip/Dots") as DotLayer
	assert_not_null(dots, "the dots ride inside the canvas clip")
	var n: int = mini(dots.visible_dots(), 20)
	assert_gt(n, 0, "the running design shows traffic dots")
	for i in n:
		var nearest: Dictionary = graph.get_closest_connection_at_point(
			dots.dot_position(i), 6.0)
		assert_false(nearest.is_empty(),
			"dot %d lies on a drawn wire after pan, zoom and node move" % i)
	var hud: Control = m._run.get_node("Hud") as Control
	assert_false(
		hud.get_global_rect().intersects(
			graph.get_menu_hbox().get_global_rect()),
		"the HUD clears the canvas toolbar")
	assert_false(
		hud.get_global_rect().intersects(
			(m._run.get_node("Controls") as Control).get_global_rect()),
		"the HUD clears the speed buttons")
