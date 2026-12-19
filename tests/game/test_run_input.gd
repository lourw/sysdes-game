extends GutTest
## Run actions under real input: clicking Launch starts the run, the 1x/4x
## buttons set the clock speed, "+ server" on an app node queues add_app,
## and Retry on the result panel returns to the build screen. Wiring is
## done by dragging ports; no test emits a signal in place of an action.

const PlayerInput := preload("res://tests/helpers/player_input.gd")


func _main() -> Main:
	var scene := load("res://game/main.tscn") as PackedScene
	var m := scene.instantiate() as Main
	add_child_autofree(m)
	_hide_gut_panel()
	return m


## GUT's own run panel sits on CanvasLayer 128 and swallows real clicks
## over the game's top-right corner (Launch) and screen center (Retry).
func _hide_gut_panel() -> void:
	var panel := get_tree().root.find_child("GutScene", true, false)
	if panel != null:
		panel.visible = false


func _graph(m: Main) -> GraphEdit:
	return m.get_node("BuildView/Layout/Graph") as GraphEdit


## Spread a placed component out (design and canvas) so the drags below
## have room, the way a player dragging nodes would.
func _place(m: Main, id: String, pos: Vector2) -> void:
	m._build.design.nodes[id]["position"] = [pos.x, pos.y]
	(_graph(m).get_node(id) as GraphNode).position_offset = pos


## Wire two placed components by dragging the output port onto the input
## port with real mouse events, like a player.
func _wire(m: Main, from_id: String, to_id: String) -> void:
	await wait_process_frames(3)
	var from := _graph(m).get_node(from_id) as ComponentNode
	var to := _graph(m).get_node(to_id) as ComponentNode
	var start := from.global_position + from.get_output_port_position(0)
	var end := to.global_position + to.get_input_port_position(0)
	PlayerInput.drag(get_viewport(), start, end)
	await wait_process_frames(2)


## A client -> db design wired entirely with drags; opens Launch.
func _wire_client_to_db(m: Main) -> void:
	var db := m._build.add_component("db")
	_place(m, "client_1", Vector2(100, 150))
	_place(m, db, Vector2(400, 150))
	await _wire(m, "client_1", db)


func test_clicking_launch_starts_the_run() -> void:
	var m := _main()
	await _wire_client_to_db(m)
	assert_eq(m._build.design.edges.size(), 1, "the drag wired the design")
	assert_false(m._launch.disabled, "a wired design opens Launch")
	PlayerInput.click_control(m._launch)
	assert_eq(m.state, "run", "clicking Launch starts the run")


func test_clicking_4x_speeds_up_the_run() -> void:
	var m := _main()
	m.level["length"] = 30
	await _wire_client_to_db(m)
	PlayerInput.click_control(m._launch)
	await wait_process_frames(1)
	assert_eq(m.state, "run", "the run is live")
	PlayerInput.click_control(m._run.get_node("Controls/Speed4x") as Button)
	assert_eq(m._run._clock.speed, 4.0, "clicking 4x sets the clock to 4x")
	PlayerInput.click_control(m._run.get_node("Controls/Speed1x") as Button)
	assert_eq(m._run._clock.speed, 1.0, "clicking 1x brings the speed back")


func test_clicking_add_server_queues_it() -> void:
	var m := _main()
	m.level["length"] = 30
	var app := m._build.add_component("app")
	var db := m._build.add_component("db")
	_place(m, "client_1", Vector2(100, 150))
	_place(m, app, Vector2(320, 150))
	_place(m, db, Vector2(540, 150))
	await _wire(m, "client_1", app)
	await _wire(m, app, db)
	assert_eq(m._build.design.edges.size(), 2, "the client -> app -> db design is wired")
	PlayerInput.click_control(m._launch)
	await wait_process_frames(2)
	assert_eq(m.state, "run", "the run is live")
	var btn := m.find_child("AddServer", true, false) as Button
	assert_not_null(btn, "the app node offers + server during a run")
	PlayerInput.click_control(btn)
	var log: Array = m._run._sim.action_log
	for i in 100:
		if not log.is_empty():
			break
		await get_tree().process_frame
	assert_eq(log.size(), 1, "the click queued exactly one action")
	assert_eq(str(log[0][1]["kind"]), "add_app", "the logged action is add_app")


func test_clicking_retry_returns_to_build() -> void:
	var m := _main()
	m.level["length"] = 3
	await _wire_client_to_db(m)
	PlayerInput.click_control(m._launch)
	for i in 100:
		if m.state == "result":
			break
		await get_tree().process_frame
	assert_eq(m.state, "result", "the 3-tick run lands on the result panel")
	var retry := m.find_child("Retry", true, false) as Button
	assert_not_null(retry, "the result panel offers Retry")
	PlayerInput.click_control(retry)
	assert_eq(m.state, "build", "clicking Retry returns to the build screen")


func test_clicking_retry_keeps_the_design() -> void:
	var m := _main()
	m.level["length"] = 3
	var app := m._build.add_component("app")
	var db := m._build.add_component("db")
	_place(m, "client_1", Vector2(100, 150))
	_place(m, app, Vector2(320, 150))
	_place(m, db, Vector2(540, 150))
	await _wire(m, "client_1", app)
	await _wire(m, app, db)
	assert_eq(m._build.design.edges.size(), 2, "the client -> app -> db design is wired")
	PlayerInput.click_control(
		m._build.component(app).get_node("CountRow/Plus") as Button)
	assert_eq(int(m._build.design.nodes[app]["count"]), 2, "+ server raised the count")
	var before: Dictionary = m._build.design.to_dict().duplicate(true)
	PlayerInput.click_control(m._launch)
	for i in 100:
		if m.state == "result":
			break
		await get_tree().process_frame
	assert_eq(m.state, "result", "the 3-tick run lands on the result panel")
	var retry := m.find_child("Retry", true, false) as Button
	assert_not_null(retry, "the result panel offers Retry")
	PlayerInput.click_control(retry)
	assert_eq(m.state, "build", "clicking Retry returns to the build screen")
	assert_eq(m._build.design.to_dict(), before,
		"Retry keeps the design: nodes, wires, positions and counts")
	assert_eq(_graph(m).get_connection_list().size(), 2,
		"the canvas still shows both wires")
	assert_false(m._launch.disabled, "Launch is enabled again after Retry")


func test_retry_clears_run_metrics() -> void:
	var m := _main()
	m.level["length"] = 3
	var app := m._build.add_component("app")
	var db := m._build.add_component("db")
	_place(m, "client_1", Vector2(100, 150))
	_place(m, app, Vector2(320, 150))
	_place(m, db, Vector2(540, 150))
	await _wire(m, "client_1", app)
	await _wire(m, app, db)
	PlayerInput.click_control(m._launch)
	for i in 100:
		if m.state == "result":
			break
		await get_tree().process_frame
	assert_eq(m.state, "result", "the 3-tick run lands on the result panel")
	# Force the stale run look so the assertions below can't pass by accident.
	m._build.component(app).show_metrics({"rho": 0.97, "healthy": true, "servers": 3})
	var retry := m.find_child("Retry", true, false) as Button
	assert_not_null(retry, "the result panel offers Retry")
	PlayerInput.click_control(retry)
	assert_eq(m.state, "build", "clicking Retry returns to the build screen")
	for id: String in m._build.design.nodes:
		var node := m._build.component(str(id))
		assert_eq(node.self_modulate, Color.WHITE, "%s keeps no run tint" % id)
		var metrics := node.get_node_or_null("Metrics") as Label
		assert_true(metrics == null or not metrics.visible,
			"%s shows no run metrics" % id)
	assert_eq(m._build.component(app).get_node("CountRow/Count").text, "1",
		"the app node shows its build-mode count, not the run's live count")
	# A new run must draw the metrics again: clear_metrics hid the label.
	PlayerInput.click_control(m._launch)
	var app_metrics := m._build.component(app).get_node_or_null("Metrics") as Label
	assert_not_null(app_metrics, "the app node got its Metrics label in the run")
	for i in 100:
		if app_metrics.visible:
			break
		await get_tree().process_frame
	assert_true(app_metrics.visible, "Launch again shows run metrics on the app node")


func test_clicking_clear_and_confirming_empties_the_canvas() -> void:
	var m := _main()
	await _wire_client_to_db(m)
	assert_false(m._launch.disabled, "the wired design opens Launch")
	PlayerInput.click_control(m._build._clear_button)
	await wait_process_frames(2)
	assert_true(m._build._clear_dialog.visible, "clicking Clear opens the dialog")
	PlayerInput.click_control(m._build._clear_dialog.get_ok_button())
	await wait_process_frames(2)
	assert_true(m._build.design.nodes.has("client_1"), "the design keeps client_1")
	assert_eq(m._build.design.nodes.size(), 1, "only the fresh client is left in the design")
	assert_eq(m._build.design.edges.size(), 0, "the design has no wires")
	assert_eq(_graph(m).get_connection_list().size(), 0, "the canvas draws no wires")
	var canvas_ids: Array[String] = []
	for child in _graph(m).get_children():
		if child is ComponentNode:
			canvas_ids.append((child as ComponentNode).comp_id)
	assert_eq(canvas_ids, ["client_1"], "the canvas holds only the fresh client")
	assert_true(m._launch.disabled, "an unwired client closes Launch again")


func test_cancelling_clear_keeps_the_design() -> void:
	var m := _main()
	await _wire_client_to_db(m)
	var before: Dictionary = m._build.design.to_dict().duplicate(true)
	PlayerInput.click_control(m._build._clear_button)
	await wait_process_frames(2)
	assert_true(m._build._clear_dialog.visible, "clicking Clear opens the dialog")
	PlayerInput.click_control(m._build._clear_dialog.get_cancel_button())
	await wait_process_frames(2)
	assert_false(m._build._clear_dialog.visible, "Cancel closes the dialog")
	assert_eq(m._build.design.to_dict(), before,
		"Cancel leaves the design unchanged: nodes, wires, positions and counts")
	assert_eq(_graph(m).get_connection_list().size(), 1, "the wire is still drawn")
	assert_false(m._launch.disabled, "Launch stays enabled after Cancel")


func test_clear_is_hidden_outside_build_mode() -> void:
	var m := _main()
	m.level["length"] = 3
	assert_true(m._build._clear_button.visible, "Clear is visible in build mode")
	await _wire_client_to_db(m)
	PlayerInput.click_control(m._launch)
	await wait_process_frames(2)
	assert_eq(m.state, "run", "the run is live")
	assert_false(m._build._clear_button.visible, "Clear is hidden during a run")
	for i in 100:
		if m.state == "result":
			break
		await get_tree().process_frame
	assert_eq(m.state, "result", "the 3-tick run lands on the result panel")
	assert_false(m._build._clear_button.visible, "Clear stays hidden on the result screen")
	var retry := m.find_child("Retry", true, false) as Button
	assert_not_null(retry, "the result panel offers Retry")
	PlayerInput.click_control(retry)
	assert_eq(m.state, "build", "clicking Retry returns to the build screen")
	assert_true(m._build._clear_button.visible, "Clear is visible again after Retry")
