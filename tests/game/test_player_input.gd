extends GutTest
## Player input: every build action — palette add, count +/-, unplugging a
## wire, Delete on a selected node — is performed with real mouse and key
## events through the viewport, never by emitting a signal.

const PlayerInput := preload("res://tests/helpers/player_input.gd")


func _view() -> BuildView:
	var scene := load("res://game/build/build_view.tscn") as PackedScene
	var view := scene.instantiate() as BuildView
	add_child_autofree(view)
	return view


func _press_counter() -> Array[int]:
	var presses: Array[int] = [0]
	return presses


func test_click_control_presses_a_button() -> void:
	var presses := _press_counter()
	var button := Button.new()
	button.text = "Press me"
	button.reset_size()
	add_child_autofree(button)
	button.pressed.connect(func() -> void: presses[0] += 1)

	PlayerInput.click_control(button)
	await wait_process_frames(2)
	assert_eq(presses[0], 1, "a helper click presses the button exactly once")


func test_click_control_skips_a_disabled_button() -> void:
	var presses := _press_counter()
	var button := Button.new()
	button.text = "Disabled"
	button.disabled = true
	button.reset_size()
	add_child_autofree(button)
	button.pressed.connect(func() -> void: presses[0] += 1)

	PlayerInput.click_control(button)
	await wait_process_frames(2)
	assert_eq(presses[0], 0, "a disabled button never presses")


func test_clicking_the_palette_adds_a_component() -> void:
	var view := _view()
	await wait_process_frames(3)
	var button := view.get_node("Layout/Palette/app") as Button
	assert_eq(button.text, "Add app", "the palette button offers the app type")

	PlayerInput.click_control(button)
	await wait_process_frames(3)
	assert_true(view.design.nodes.has("app_1"), "the design gained app_1")


func test_clicking_plus_raises_the_count() -> void:
	var view := _view()
	var id := view.add_component("app")
	await wait_process_frames(3)
	var plus := view.get_node("Layout/Graph/" + id + "/CountRow/Plus") as Button

	PlayerInput.click_control(plus)
	await wait_process_frames(3)
	assert_eq(view.design.nodes[id]["count"], 2, "the design count is 2")


func test_dragging_a_wire_off_its_port_unplugs_it() -> void:
	var view := _view()
	var from_id := view.add_component("client")
	var to_id := view.add_component("lb")
	var graph := view.get_node("Layout/Graph") as GraphEdit
	var client := graph.get_node("client_1") as ComponentNode
	var lb := graph.get_node("lb_1") as ComponentNode
	client.position_offset = Vector2(100, 150)
	lb.position_offset = Vector2(400, 150)
	await wait_process_frames(3)
	var client_out := client.global_position + client.get_output_port_position(0)
	var lb_in := lb.global_position + lb.get_input_port_position(0)

	PlayerInput.drag(get_viewport(), client_out, lb_in)
	await wait_process_frames(3)
	assert_eq(view.design.edges, [[from_id, to_id]], "the wire exists first")
	assert_eq(graph.get_connection_list().size(), 1, "the wire is drawn")

	# Grab the wire at the lb's input port and drop it on empty canvas.
	PlayerInput.drag(get_viewport(), lb_in, Vector2(650.0, 520.0))
	await wait_process_frames(3)
	assert_eq(view.design.edges.size(), 0, "the drag off the port unplugged it")
	assert_eq(graph.get_connection_list().size(), 0, "the canvas has no wire")


func test_delete_key_removes_the_selected_component() -> void:
	var view := _view()
	var id := view.add_component("app")
	await wait_process_frames(3)
	var node := view.get_node("Layout/Graph/" + id) as ComponentNode
	# A real click on the title bar selects the node...
	PlayerInput.click(get_viewport(), node.global_position + Vector2(30.0, 10.0))
	await wait_process_frames(3)

	# ...and the Delete key removes it from the design and the canvas.
	PlayerInput.press_key(get_viewport(), KEY_DELETE)
	await wait_process_frames(3)
	assert_false(view.design.nodes.has(id), "the design lost the component")
