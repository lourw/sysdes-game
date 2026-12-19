extends GutTest
## Build view: a palette button puts a component on the canvas and in the
## Design, and deleting the selected node takes it out of both again.

const PlayerInput := preload("res://tests/helpers/player_input.gd")


func _view() -> BuildView:
	var scene := load("res://game/build/build_view.tscn") as PackedScene
	var view := scene.instantiate() as BuildView
	add_child_autofree(view)
	return view


func _canvas(view: BuildView) -> GraphEdit:
	return view.get_node("Layout/Graph") as GraphEdit


func _canvas_ids(view: BuildView) -> Array[String]:
	var ids: Array[String] = []
	for c in _canvas(view).get_children():
		if c is ComponentNode:
			ids.append((c as ComponentNode).comp_id)
	return ids


func test_palette_button_adds_component() -> void:
	var view := _view()
	var button := view.get_node("Layout/Palette/app") as Button
	assert_not_null(button, "the palette has a button per component type")
	button.pressed.emit()
	assert_eq(view.design.nodes.size(), 1, "the design gained a node")
	var id := str(view.design.nodes.keys()[0])
	assert_eq(id, "app_1", "ids like app_1")
	assert_eq(view.design.nodes[id]["type"], "app")
	assert_eq(_canvas_ids(view), [id], "the canvas mirrors the design")


func test_wiring_adds_edge() -> void:
	var view := _view()
	var from_id := view.add_component("client")
	var to_id := view.add_component("lb")
	var graph := _canvas(view)
	graph.connection_request.emit(&"client_1", 0, &"lb_1", 0)
	assert_eq(view.design.edges, [[from_id, to_id]], "the design gained the edge")
	assert_eq(graph.get_connection_list().size(), 1, "the wire is drawn")


## Restoring a saved Design (page refresh): the canvas shows its nodes at
## their positions and counts, its wires are drawn, and ids keep counting on
## top of the restored design.
func test_show_design_draws_nodes_counts_and_wires() -> void:
	var view := _view()
	var saved := Design.new()
	saved.add_node("client_1", "client", {"position": [60.0, 40.0]})
	saved.add_node("app_1", "app", {"count": 3, "position": [310.0, 90.0]})
	saved.add_edge("client_1", "app_1")
	watch_signals(view)

	view.show_design(saved)

	assert_eq(_canvas_ids(view), ["client_1", "app_1"], "the canvas shows the saved nodes")
	var app := view.get_node("Layout/Graph/app_1") as ComponentNode
	assert_not_null(app, "the saved app is on the canvas")
	assert_eq(app.position_offset, Vector2(310.0, 90.0), "the app sits at its saved position")
	assert_eq((app.get_node("CountRow/Count") as Label).text, "3", "the app shows its saved count")
	assert_eq(_canvas(view).get_connection_list().size(), 1, "the saved wire is drawn")
	assert_signal_emit_count(view, "design_changed", 1, "main hears about the restored design once")
	assert_eq(view.add_component("app"), "app_2", "new ids continue after the restored design")


## Dragging from a client's output port to an lb's input port with real
## mouse events must produce the edge and the wire: Godot sends the
## connection_request itself, with its own 4 arguments.
func test_dragging_between_ports_draws_a_wire() -> void:
	var view := _view()
	var from_id := view.add_component("client")
	var to_id := view.add_component("lb")
	var graph := _canvas(view)
	var client := graph.get_node("client_1") as ComponentNode
	var lb := graph.get_node("lb_1") as ComponentNode
	client.position_offset = Vector2(100, 150)
	lb.position_offset = Vector2(400, 150)
	await wait_process_frames(3)
	var start := client.global_position + client.get_output_port_position(0)
	var end := lb.global_position + lb.get_input_port_position(0)

	PlayerInput.drag(get_viewport(), start, end)

	await wait_process_frames(2)
	assert_eq(view.design.edges, [[from_id, to_id]], "the drag added the edge")
	assert_eq(graph.get_connection_list().size(), 1, "the wire is drawn")


func test_cycle_shows_reason_and_draws_no_wire() -> void:
	var view := _view()
	view.add_component("app")
	view.add_component("app")
	var graph := _canvas(view)
	graph.connection_request.emit(&"app_1", 0, &"app_2", 0)
	graph.connection_request.emit(&"app_2", 0, &"app_1", 0)
	assert_eq(view.design.edges.size(), 1, "the cycle was refused")
	assert_eq(graph.get_connection_list().size(), 1, "no wire drawn for the refused edge")
	var status := view.get_node("Status") as Label
	assert_eq(status.text, "Cycle", "the reason shows in the status label")


func test_instance_count_updates_design_and_stops_at_one() -> void:
	var view := _view()
	var id := view.add_component("app")
	var node := view.get_node("Layout/Graph/" + id) as ComponentNode
	assert_not_null(node, "the app node is on the canvas")
	var plus := node.get_node("CountRow/Plus") as Button
	var minus := node.get_node("CountRow/Minus") as Button
	assert_not_null(plus, "app nodes show - N +")
	plus.pressed.emit()
	plus.pressed.emit()
	assert_eq(view.design.nodes[id]["count"], 3, "plus adds instances to the design")
	for i in 5:
		minus.pressed.emit()
	assert_eq(view.design.nodes[id]["count"], 1, "the count never drops below 1")
	assert_eq((node.get_node("CountRow/Count") as Label).text, "1", "the node shows the count")
	for i in 25:
		plus.pressed.emit()
	assert_eq(view.design.nodes[id]["count"], 20, "the count never exceeds 20")


func test_moving_a_component_updates_the_design() -> void:
	var view := _view()
	var id := view.add_component("db")
	await wait_process_frames(3)
	var node := view.get_node("Layout/Graph/" + id) as ComponentNode
	assert_not_null(node, "the db node is on the canvas")
	var before := node.position_offset
	# Grab the title bar and drag the node across the canvas.
	var grab := node.global_position + Vector2(30.0, 10.0)
	PlayerInput.drag(get_viewport(), grab, grab + Vector2(300.0, 100.0))
	await wait_process_frames(2)

	assert_ne(node.position_offset, before, "the drag moved the node")
	var expected: Array = view.design.nodes[id]["position"]
	assert_eq(
		Vector2(float(expected[0]), float(expected[1])),
		node.position_offset,
		"the design holds the node's current position"
	)


func test_delete_removes_component() -> void:
	var view := _view()
	var id := view.add_component("app")
	var node := view.get_node("Layout/Graph/" + id) as ComponentNode
	assert_not_null(node, "add_component put a node on the canvas")
	# Select the node, then the editor asks to delete the selection.
	node.node_selected.emit()
	_canvas(view).delete_nodes_request.emit()
	await get_tree().process_frame
	assert_false(view.design.nodes.has(id), "the design lost the node")
	assert_eq(_canvas_ids(view), [], "the canvas lost the node")


func test_new_components_do_not_overlap() -> void:
	var view := _view()
	var ids: Array[String] = []
	var types: Array[String] = ["client", "lb", "app", "db"]
	for type in types:
		ids.append(view.add_component(type))
	await wait_process_frames(3)
	var nodes: Array[ComponentNode] = []
	for id in ids:
		var node := view.get_node("Layout/Graph/" + id) as ComponentNode
		assert_not_null(node, "%s is on the canvas" % id)
		nodes.append(node)
	for i in nodes.size():
		for j in range(i + 1, nodes.size()):
			assert_false(
				nodes[i].get_global_rect().intersects(nodes[j].get_global_rect()),
				"%s and %s do not overlap" % [nodes[i].comp_id, nodes[j].comp_id]
			)
		var expected: Array = view.design.nodes[ids[i]]["position"]
		assert_eq(
			nodes[i].position_offset,
			Vector2(float(expected[0]), float(expected[1])),
			"%s sits at its design position" % ids[i]
		)


## Players must be able to learn the canvas gestures: the palette always
## shows a controls list covering panning, zooming, moving, connecting,
## disconnecting and deleting, without growing past its 140 px.
func test_controls_help_is_visible() -> void:
	var view := _view()
	var palette := view.get_node("Layout/Palette") as VBoxContainer
	assert_not_null(palette, "the palette exists")
	var help := view.get_node("Layout/Palette/Help") as Label
	assert_not_null(help, "the palette has a controls help label")
	assert_true(help.is_inside_tree(), "the help label is in the tree")
	assert_true(help.visible, "the help label is visible")
	for phrase: String in [
		"Move canvas", "Zoom", "Move component",
		"Connect", "Disconnect", "Delete",
	]:
		assert_true(help.text.contains(phrase), "the help mentions %s" % phrase)
	await wait_process_frames(2)
	assert_eq(palette.size.x, 140.0, "the palette is still 140 px wide")


## Space held across a left drag: no PlayerInput helper covers this (press_key
## releases at once and drag sends no keys), so push the same real events by
## hand. Godot 4 mouse events carry no keycode and GraphEdit reads the held
## Space from the Input singleton, so the key events go through
## Input.parse_input_event — the engine's own entry point, which queues the
## event and updates that state by the next frame (hence the awaits); the
## mouse events go through the viewport exactly like PlayerInput does.
func _space_drag(at: Vector2, delta: Vector2) -> void:
	var viewport := get_viewport()

	var space_down := InputEventKey.new()
	space_down.keycode = KEY_SPACE
	space_down.physical_keycode = KEY_SPACE
	space_down.pressed = true
	Input.parse_input_event(space_down)
	await wait_process_frames(1)

	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = at
	press.global_position = at
	viewport.push_input(press, true)

	var last := at
	for i in range(1, 6):
		var motion := InputEventMouseMotion.new()
		motion.position = at + delta * float(i) / 5.0
		motion.global_position = motion.position
		motion.relative = motion.position - last
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT
		viewport.push_input(motion, true)
		last = motion.position

	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = at + delta
	release.global_position = release.position
	viewport.push_input(release, true)

	var space_up := InputEventKey.new()
	space_up.keycode = KEY_SPACE
	space_up.physical_keycode = KEY_SPACE
	space_up.pressed = false
	Input.parse_input_event(space_up)
	await wait_process_frames(1)


## GraphEdit only sees the Space key while it has keyboard focus, so the view
## must focus the canvas when it opens and after each palette press. The drag
## point sits left of GUT's own output panel, on an empty part of the canvas.
func test_space_drag_moves_the_canvas_without_a_click_first() -> void:
	var view := _view()
	await wait_process_frames(3)
	var graph := _canvas(view)

	var before := graph.scroll_offset
	await _space_drag(Vector2(450.0, 350.0), Vector2(80.0, 60.0))
	await wait_process_frames(2)
	assert_ne(graph.scroll_offset, before, "Space + drag pans the canvas as soon as the view opens")

	PlayerInput.click_control(view.get_node("Layout/Palette/db") as Button)
	await wait_process_frames(2)
	assert_eq(view.design.nodes.size(), 1, "the click really pressed the Add button")
	before = graph.scroll_offset
	await _space_drag(Vector2(450.0, 350.0), Vector2(-70.0, -50.0))
	await wait_process_frames(2)
	assert_ne(graph.scroll_offset, before, "Space + drag pans again right after an Add button is pressed")


## The zoom reset button reads the zoom as a percentage instead of the "1"
## icon, follows zoom changes, and clicking it returns the zoom to 100%.
func test_zoom_reset_shows_the_percentage() -> void:
	var view := _view()
	await wait_process_frames(2)
	var graph := _canvas(view)
	var button: Button = null
	for c in graph.get_menu_hbox().get_children():
		if c is Button and (c as Button).tooltip_text == "Zoom Reset":
			button = c as Button
	assert_not_null(button, "the menu has a zoom reset button")
	assert_eq(button.text, "100%", "the button shows the zoom as a percentage")
	assert_null(button.icon, "the percentage replaces the icon")

	graph.zoom = 1.5
	await wait_process_frames(2)
	assert_eq(button.text, "150%", "zoom 1.5 reads 150%")

	PlayerInput.click_control(button)
	await wait_process_frames(2)
	assert_eq(graph.zoom, 1.0, "clicking the button resets the zoom")
	assert_eq(button.text, "100%", "and the text follows back to 100%")


## wire_points returns the wire exactly as GraphEdit draws it: after the
## player pans, zooms and moves a node, the first, middle and last points of
## the returned curve still lie on the drawn wire.
func test_wire_points_match_the_drawn_wire() -> void:
	var view := _view()
	var from_id := view.add_component("client")
	var to_id := view.add_component("db")
	var graph := _canvas(view)
	var client := graph.get_node("client_1") as ComponentNode
	var db := graph.get_node("db_1") as ComponentNode
	client.position_offset = Vector2(100, 150)
	db.position_offset = Vector2(400, 150)
	await wait_process_frames(3)
	var start := client.global_position + client.get_output_port_position(0)
	var end := db.global_position + db.get_input_port_position(0)

	PlayerInput.drag(get_viewport(), start, end)
	await wait_process_frames(2)
	assert_eq(graph.get_connection_list().size(), 1, "the drag wired client to db")

	db.position_offset = Vector2(500, 120)
	graph.zoom = 1.5
	graph.scroll_offset = Vector2(40, 30)
	await wait_process_frames(3)

	var points := view.wire_points(from_id, to_id)
	assert_gt(points.size(), 2, "the drawn wire is a curve of several points")
	for i in [0, points.size() / 2, points.size() - 1]:
		var nearest: Dictionary = graph.get_closest_connection_at_point(points[i], 6.0)
		assert_false(nearest.is_empty(), "wire point %d lies on the drawn wire" % i)


## While locked the Design is frozen but the canvas stays interactive: the
## palette buttons and the app's - / + are disabled, clicking + leaves the
## count alone, dragging between ports adds no edge, yet dragging a node's
## title bar still moves it and the canvas keeps its mouse input.
func test_locked_canvas_still_moves_but_cannot_be_edited() -> void:
	var view := _view()
	var client_id := view.add_component("client")
	var app_id := view.add_component("app")
	var db_id := view.add_component("db")
	await wait_process_frames(3)
	var graph := _canvas(view)
	var client := view.get_node("Layout/Graph/" + client_id) as ComponentNode
	var app := view.get_node("Layout/Graph/" + app_id) as ComponentNode
	var db := view.get_node("Layout/Graph/" + db_id) as ComponentNode

	view.set_locked(true)

	var app_button := view.get_node("Layout/Palette/app") as Button
	var plus := app.get_node("CountRow/Plus") as Button
	var minus := app.get_node("CountRow/Minus") as Button
	assert_true(app_button.disabled, "the palette buttons are disabled while locked")
	assert_true(plus.disabled, "the app's + is disabled while locked")
	assert_true(minus.disabled, "the app's - is disabled while locked")

	# A real click on + must not budge the count.
	PlayerInput.click_control(plus)
	await wait_process_frames(1)
	assert_eq(int(view.design.nodes[app_id]["count"]), 1, "clicking + leaves the count alone")

	# Dragging from the client's output port onto the db's input port
	# must not create an edge.
	var start := client.global_position + client.get_output_port_position(0)
	var end := db.global_position + db.get_input_port_position(0)
	PlayerInput.drag(get_viewport(), start, end)
	await wait_process_frames(2)
	assert_eq(view.design.edges.size(), 0, "dragging between two ports adds no edge")
	assert_eq(graph.get_connection_list().size(), 0, "and no wire is drawn")

	# Moving a node by its title bar still works while locked.
	var before := app.position_offset
	var grab := app.global_position + Vector2(30.0, 10.0)
	PlayerInput.drag(get_viewport(), grab, grab + Vector2(120.0, 40.0))
	await wait_process_frames(2)
	assert_ne(app.position_offset, before, "dragging a node's title bar still moves it")

	assert_eq(graph.mouse_filter, Control.MOUSE_FILTER_STOP,
		"the canvas keeps its mouse input so panning and zooming still work")

	view.set_locked(false)
	assert_false(app_button.disabled, "the palette button is enabled again after unlocking")
	assert_false(plus.disabled, "the app's + is enabled again after unlocking")


## Clearing the canvas returns view and Design to the starting state: only a
## fresh, unwired client_1 is left on the canvas and in the Design, with no
## wires. Checked with no frame wait: the dying nodes must not be findable
## under their old ids even while they are still queued for deletion.
func test_clear_canvas_leaves_a_fresh_client() -> void:
	var view := _view()
	view.add_component("client")
	view.add_component("app")
	view.add_component("db")
	var graph := _canvas(view)
	graph.connection_request.emit(&"client_1", 0, &"app_1", 0)
	graph.connection_request.emit(&"app_1", 0, &"db_1", 0)

	view.clear_canvas()

	assert_eq(view.design.nodes.keys(), ["client_1"], "the Design keeps only a fresh client")
	assert_eq(view.design.edges, [], "the Design lost every edge")
	assert_eq(graph.get_connection_list().size(), 0, "no wire is drawn")
	var children: Array[ComponentNode] = []
	for c in graph.get_children():
		if c is ComponentNode:
			children.append(c as ComponentNode)
	assert_eq(children.size(), 1, "exactly one component is on the canvas")
	assert_eq(children[0].comp_id, "client_1", "it is the fresh client")
	var fresh := view.component("client_1")
	assert_not_null(fresh, "the fresh client is findable by id")
	assert_false(fresh.is_queued_for_deletion(), "component() returns the live node, not a dying namesake")


## Clearing is an edit: while a run is live and the Design is locked,
## clear_canvas() must leave every node and edge exactly as it was.
func test_clear_canvas_does_nothing_while_locked() -> void:
	var view := _view()
	view.add_component("client")
	view.add_component("app")
	var graph := _canvas(view)
	graph.connection_request.emit(&"client_1", 0, &"app_1", 0)

	view.set_locked(true)
	view.clear_canvas()

	assert_eq(view.design.nodes.keys(), ["client_1", "app_1"], "the locked Design keeps its nodes")
	assert_eq(view.design.edges, [["client_1", "app_1"]], "the locked Design keeps its edge")
	assert_eq(_canvas_ids(view), ["client_1", "app_1"], "the canvas keeps its nodes")
	assert_eq(graph.get_connection_list().size(), 1, "the wire is still drawn")
