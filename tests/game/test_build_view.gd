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
