class_name BuildView
extends Control
## M1 editor: palette of component types on the left, GraphEdit on the right
## (docs/05-mvp-scope.md). The Design is the source of truth; the canvas and
## the palette only mirror it.


const TYPES: Array[String] = ["client", "lb", "app", "db"]

var design: Design = Design.new()

var _graph: GraphEdit
var _selected: ComponentNode
var _status: Label
var _status_timer: Timer


func _ready() -> void:
	_graph = $Layout/Graph
	var palette: VBoxContainer = $Layout/Palette
	for type in TYPES:
		var button := Button.new()
		button.name = type
		button.text = "Add " + type
		button.pressed.connect(_on_palette_pressed.bind(type))
		palette.add_child(button)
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


func add_component(type: String) -> String:
	var id := _next_id(type)
	var pos := Vector2(60.0, 40.0 + 100.0 * float(design.nodes.size()))
	design.add_node(id, type, {"position": [pos.x, pos.y]})
	var node := ComponentNode.new()
	node.setup(id, type)
	node.position = pos
	node.delete_request.connect(_on_delete_request.bind(node))  # X button
	node.count_changed.connect(_on_count_changed)
	_graph.add_child(node)
	return id


func _next_id(type: String) -> String:
	var i := 1
	while design.nodes.has("%s_%d" % [type, i]):
		i += 1
	return "%s_%d" % [type, i]


func _delete(node: ComponentNode) -> void:
	_selected = null
	design.remove_node(node.comp_id)
	node.queue_free()


func _on_palette_pressed(type: String) -> void:
	add_component(type)


func _on_node_selected(node: Node) -> void:
	_selected = node as ComponentNode


func _on_node_deselected(node: Node) -> void:
	if _selected == node:
		_selected = null


func _on_delete_request(node: ComponentNode) -> void:
	_delete(node)


func _on_delete_nodes_request() -> void:
	if _selected != null:
		_delete(_selected)


func _on_count_changed(id: String, count: int) -> void:
	if design.nodes.has(id):
		design.nodes[id]["count"] = count


func _on_connection_request(from_node: StringName, from_port: int, to_node: StringName, to_port: int, _type: int) -> void:
	var reason := design.add_edge(str(from_node), str(to_node))
	if reason == "":
		_graph.connect_node(str(from_node), from_port, str(to_node), to_port)
	_show_status(reason)


func _on_disconnection_request(from_node: StringName, from_port: int, to_node: StringName, to_port: int) -> void:
	design.remove_edge(str(from_node), str(to_node))
	_graph.disconnect_node(str(from_node), from_port, str(to_node), to_port)


func _show_status(message: String) -> void:
	_status_timer.stop()
	_status.text = message
	if message != "":
		_status_timer.start()


func _clear_status() -> void:
	_status.text = ""
