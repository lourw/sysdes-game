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


## Empty the canvas for a new design (Retry leaves it empty, no client).
func reset_canvas() -> void:
	_selected = null
	design.nodes.clear()
	design.edges.clear()
	for child in _graph.get_children():
		if child is ComponentNode:
			(child as ComponentNode).queue_free()
	design_changed.emit()


## Editing the graph is build-only: main locks it for the whole run.
## (GraphEdit.editable is read-only in this engine, so the lock drops the
## graph's mouse input and guards the handlers that mutate the Design.)
func set_locked(locked: bool) -> void:
	_locked = locked
	_graph.mouse_filter = Control.MOUSE_FILTER_IGNORE if locked \
		else Control.MOUSE_FILTER_STOP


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
