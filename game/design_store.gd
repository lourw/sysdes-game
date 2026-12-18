class_name DesignStore
extends RefCounted
## Writes a Design to a JSON file and reads it back. Design.from_dict trusts
## its input, so read() validates the parsed data first and returns null for
## anything unusable (missing, corrupt, wrong version, bad node or edge).


const VERSION := 1


static func encode(design: Design) -> String:
	# sort_keys stays false: node order breaks ties in Design.topo_order.
	return JSON.stringify(design.to_dict(), "", false)


static func write(path: String, text: String) -> bool:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_warning("DesignStore: cannot open %s for writing" % path)
		return false
	file.store_string(text)
	file.close()
	return true


static func read(path: String) -> Design:
	if not FileAccess.file_exists(path):
		return null
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_warning("DesignStore: cannot open %s for reading" % path)
		return null
	var text: String = file.get_as_text()
	file.close()
	var json := JSON.new()
	if json.parse(text) != OK:
		return null  # JSON.parse_string would log an error on bad text
	return _build(json.data)


static func _build(data: Variant) -> Design:
	if typeof(data) != TYPE_DICTIONARY:
		return null
	if not _is_number(data.get("version")) or int(data["version"]) != VERSION:
		return null
	var nodes: Variant = data.get("nodes")
	var edges: Variant = data.get("edges")
	if typeof(nodes) != TYPE_DICTIONARY or typeof(edges) != TYPE_ARRAY:
		return null
	for id: String in nodes:
		if not _is_valid_node(nodes[id]):
			return null
	for edge: Variant in edges:
		if not _is_valid_edge(edge):
			return null
	var design := Design.from_dict({"version": VERSION, "nodes": nodes, "edges": []})
	for edge: Variant in edges:
		if design.add_edge(str(edge[0]), str(edge[1])) != "":
			return null  # refused edge (unknown node, cycle, ...) means unusable
	return design


static func _is_valid_node(node: Variant) -> bool:
	if typeof(node) != TYPE_DICTIONARY:
		return false
	if typeof(node.get("type")) != TYPE_STRING:
		return false
	if not _is_number(node.get("count")):
		return false
	var position: Variant = node.get("position")
	if typeof(position) != TYPE_ARRAY or position.size() != 2:
		return false
	return _is_number(position[0]) and _is_number(position[1])


static func _is_valid_edge(edge: Variant) -> bool:
	if typeof(edge) != TYPE_ARRAY or edge.size() != 2:
		return false
	return typeof(edge[0]) == TYPE_STRING and typeof(edge[1]) == TYPE_STRING


static func _is_number(value: Variant) -> bool:
	return typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT
