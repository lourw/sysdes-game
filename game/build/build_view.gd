class_name BuildView
extends Control
## M1 editor: palette of component types on the left, GraphEdit on the right
## (docs/05-mvp-scope.md). The Design is the source of truth; the canvas and
## the palette only mirror it.


signal design_changed  # main listens to re-check whether Launch may open

const TYPES: Array[String] = ["client", "lb", "app", "db"]

const CONTROLS_HELP: String = """Move canvas: hold Space and drag, or middle-drag

Zoom: scroll

Move component: drag its title

Connect: drag from a right dot to a left dot

Disconnect: drag the wire off the left dot

Delete: select, then press Delete"""

var design: Design = Design.new()

var _graph: GraphEdit
var _selected: ComponentNode
var _status: Label
var _status_timer: Timer
var _zoom_reset: Button  # GraphEdit's built-in button, repurposed to read "100%"
var _locked: bool = false  # true during a run: the Design must not change
var _clear_button: Button  # toolbar "Clear"; hidden while the Design is locked
var _clear_dialog: ConfirmationDialog  # "really clear?" guard against stray clicks


func _ready() -> void:
	_graph = $Layout/Graph
	var palette: VBoxContainer = $Layout/Palette
	for type in TYPES:
		var button := Button.new()
		button.name = type
		button.text = "Add " + type
		button.pressed.connect(_on_palette_pressed.bind(type))
		palette.add_child(button)
	var help := Label.new()
	help.name = "Help"
	help.text = CONTROLS_HELP
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.add_theme_font_size_override("font_size", 12)
	help.modulate = Color(1.0, 1.0, 1.0, 0.7)  # Slightly dimmed: a reminder, not the focus
	# Pin the width: an autowrap Label measured at width 0 reports a huge min
	# height, and the resulting resize storm makes GraphEdit latch a bogus
	# scroll offset that pushes new nodes below the canvas.
	help.custom_minimum_size = Vector2(140.0, 0.0)
	palette.add_child(help)
	_graph.node_selected.connect(_on_node_selected)
	_graph.node_deselected.connect(_on_node_deselected)
	_graph.delete_nodes_request.connect(_on_delete_nodes_request)  # Delete key
	_graph.right_disconnects = true  # Right-click or drag off a port cuts a wire
	_graph.connection_request.connect(_on_connection_request)
	_graph.disconnection_request.connect(_on_disconnection_request)
	_status = Label.new()
	_status.name = "Status"  # Shown by tests; reason for a refused edge
	_status.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	add_child(_status)
	_status_timer = Timer.new()
	_status_timer.one_shot = true
	_status_timer.wait_time = 3.0
	_status_timer.timeout.connect(_clear_status)
	add_child(_status_timer)
	# GraphEdit only sees the Space key while it has keyboard focus: grab it
	# (deferred, so the tree is fully set up) and Space + drag pans the canvas
	# as soon as the build view opens.
	_graph.grab_focus.call_deferred()
	# Repurpose GraphEdit's built-in "Zoom Reset" button: show the zoom as a
	# percentage instead of the "1" icon. Clicking it already resets the zoom.
	for c in _graph.get_menu_hbox().get_children():
		if c is Button and (c as Button).tooltip_text == "Zoom Reset":
			_zoom_reset = c as Button
	if _zoom_reset != null:
		# Pin the width so the toolbar doesn't shift as the number changes.
		_zoom_reset.custom_minimum_size.x = 56.0
	# "Clear" joins the toolbar now, in BuildView's _ready, so Main's separator
	# and Launch (appended from Main._ready, which runs later) still come last.
	_clear_button = Button.new()
	_clear_button.name = "Clear"
	_clear_button.text = "Clear"
	_clear_button.tooltip_text = "Clear the canvas and start over"
	_clear_button.pressed.connect(_on_clear_pressed)
	_graph.get_menu_hbox().add_child(_clear_button)
	_clear_dialog = ConfirmationDialog.new()
	_clear_dialog.name = "ClearDialog"
	_clear_dialog.dialog_text = "Clear the canvas? This removes every component and wire."
	_clear_dialog.ok_button_text = "Clear"
	_clear_dialog.confirmed.connect(_on_clear_confirmed)
	_clear_dialog.canceled.connect(_on_clear_canceled)
	add_child(_clear_dialog)


func _process(_delta: float) -> void:
	# GraphEdit has no zoom-changed signal, so poll the zoom into the button.
	if _zoom_reset == null:
		return
	var text := "%d%%" % roundi(_graph.zoom * 100.0)
	if _zoom_reset.text != text:
		_zoom_reset.text = text
	if _zoom_reset.icon != null:
		_zoom_reset.icon = null  # GraphEdit sets it again on theme changes


func add_component(type: String) -> String:
	if _locked:
		return ""  # no edits while a run is live
	var id := _next_id(type)
	# 140 px step: an app node is 111 px tall, so stacked nodes never overlap.
	var pos := Vector2(60.0, 40.0 + 140.0 * float(design.nodes.size()))
	design.add_node(id, type, {"position": [pos.x, pos.y]})
	_draw_component(id)
	design_changed.emit()
	return id


## Mirror design.nodes[id] onto the canvas: the ComponentNode carries the
## saved type, position and count, and its signals keep the Design in sync.
func _draw_component(id: String) -> void:
	var entry: Dictionary = design.nodes[id]
	var node := ComponentNode.new()
	node.setup(id, str(entry["type"]))
	node.set_count(int(entry["count"]))  # after setup: app nodes own the label
	# GraphEdit positions GraphNode children from position_offset, not position.
	var stored: Array = entry["position"]
	node.position_offset = Vector2(float(stored[0]), float(stored[1]))
	node.delete_request.connect(_on_delete_request.bind(node))  # X button
	node.count_changed.connect(_on_count_changed)
	node.position_offset_changed.connect(_on_node_moved.bind(node))
	_graph.add_child(node)


## Show an existing Design on an empty canvas (restore after a page refresh):
## every node and wire is drawn and main is told once that the design changed.
func show_design(saved: Design) -> void:
	design = saved
	for id: String in design.nodes:
		_draw_component(id)
	for edge: Array in design.edges:
		_graph.connect_node(str(edge[0]), 0, str(edge[1]), 0)
	design_changed.emit()


## Back to the starting state: an empty canvas and a fresh, unwired client,
## in the Design too. design_changed is emitted by the new client, so main
## re-checks Launch.
func clear_canvas() -> void:
	if _locked:
		return
	_selected = null
	_graph.clear_connections()
	for child in _graph.get_children():
		if child is ComponentNode:
			# Remove it first: a queued node keeps its name until the frame
			# ends, so the new client_1 would be renamed and component()
			# would return the dying node.
			_graph.remove_child(child)
			child.queue_free()
	design = Design.new()
	add_component("client")


## Editing the design is build-only: main locks it for the whole run. The
## canvas keeps its mouse input so panning, zooming and moving nodes stay
## available; the lock instead disables every control that could change the
## Design (palette buttons, the - / + on nodes), turns off the disconnect
## gesture, and guards the handlers that mutate the Design.
func set_locked(locked: bool) -> void:
	_locked = locked
	_graph.right_disconnects = not locked
	_clear_button.visible = not locked  # clearing is a build-mode action
	for child in $Layout/Palette.get_children():
		if child is Button:  # the palette also holds the Help Label
			(child as Button).disabled = locked
	for child in _graph.get_children():
		if child is ComponentNode:
			(child as ComponentNode).set_locked(locked)


## Retry: every node on the canvas goes back to its build-mode look, losing
## the finished run's metrics label, health tint and live server count.
func clear_metrics() -> void:
	for child in _graph.get_children():
		if child is ComponentNode:
			(child as ComponentNode).clear_metrics()


## Read-only lookups for the run overlay: the player's nodes and where the
## wires are drawn, so dots can follow the curve the player sees.


## The ComponentNode with this id on the canvas, or null if there is none.
func component(id: String) -> ComponentNode:
	return _graph.get_node_or_null(id) as ComponentNode


## The canvas' rectangle in global (screen) coordinates.
func canvas_rect() -> Rect2:
	return _graph.get_global_rect()


## The wire between two nodes exactly as drawn now, as points relative to
## canvas_rect().position. Node transforms already carry the zoom, so each
## port maps straight from node space into the graph's own space.
func wire_points(from_id: String, to_id: String) -> PackedVector2Array:
	var from_node := component(from_id)
	var to_node := component(to_id)
	if from_node == null or to_node == null:
		return PackedVector2Array()
	var to_canvas := _graph.get_global_transform().affine_inverse()
	var from_point: Vector2 = to_canvas * from_node.get_global_transform() \
		* from_node.get_output_port_position(0)
	var to_point: Vector2 = to_canvas * to_node.get_global_transform() \
		* to_node.get_input_port_position(0)
	return _graph.get_connection_line(from_point, to_point)


func _next_id(type: String) -> String:
	var i := 1
	while design.nodes.has("%s_%d" % [type, i]):
		i += 1
	return "%s_%d" % [type, i]


func _delete(node: ComponentNode) -> void:
	if _locked:
		return
	_selected = null
	design.remove_node(node.comp_id)
	node.queue_free()
	design_changed.emit()


func _on_palette_pressed(type: String) -> void:
	add_component(type)
	# Clicking the Add button moved focus to it; hand it back to the canvas so
	# Space + drag keeps working after every palette press.
	_graph.grab_focus()


func _on_clear_pressed() -> void:
	_clear_dialog.popup_centered()


func _on_clear_confirmed() -> void:
	clear_canvas()
	# The dialog held the keyboard focus; give it back so Space + drag pans again.
	_graph.grab_focus()


func _on_clear_canceled() -> void:
	_graph.grab_focus()


func _on_node_selected(node: Node) -> void:
	_selected = node as ComponentNode


func _on_node_deselected(node: Node) -> void:
	if _selected == node:
		_selected = null


func _on_delete_request(node: ComponentNode) -> void:
	_delete(node)


## Godot 4.7 emits the names of the selected nodes; the editor tracks one
## selection, so delete it. The default keeps bare emits working.
func _on_delete_nodes_request(_nodes: Array = []) -> void:
	if _selected != null:
		_delete(_selected)


func _on_count_changed(id: String, count: int) -> void:
	if design.nodes.has(id):
		design.nodes[id]["count"] = count


## The run view draws components from the design, so a drag must write the
## node's new canvas position back to it. No design_changed emit: the run
## layout reads the design when it starts.
func _on_node_moved(node: ComponentNode) -> void:
	if design.nodes.has(node.comp_id):
		design.nodes[node.comp_id]["position"] = \
			[node.position_offset.x, node.position_offset.y]


func _on_connection_request(from_node: StringName, from_port: int, to_node: StringName, to_port: int) -> void:
	if _locked:
		return
	var reason := design.add_edge(str(from_node), str(to_node))
	if reason == "":
		_graph.connect_node(str(from_node), from_port, str(to_node), to_port)
		design_changed.emit()
	_show_status(reason)


func _on_disconnection_request(from_node: StringName, from_port: int, to_node: StringName, to_port: int) -> void:
	if _locked:
		return
	design.remove_edge(str(from_node), str(to_node))
	_graph.disconnect_node(str(from_node), from_port, str(to_node), to_port)
	design_changed.emit()


func _show_status(message: String) -> void:
	_status_timer.stop()
	_status.text = message
	if message != "":
		_status_timer.start()


func _clear_status() -> void:
	_status.text = ""
