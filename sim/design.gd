class_name Design
extends RefCounted
## Directed acyclic graph of components; edges point the way requests travel
## (docs/03-simulation-model.md §3). Types: client, lb, app, cache, db,
## replica, queue, worker, cdn.

var nodes: Dictionary = {}  # id -> {type, size, count, config, position}
var edges: Array = []       # [from_id, to_id], insertion order
var version: int = 0  # bumped on every real graph change (docs/03:176)
var _down: Dictionary = {}  # id -> Array[String], cached from edges
var _up: Dictionary = {}    # id -> Array[String], cached from edges
var _cached_version: int = -1  # version the caches were built at


func add_node(id: String, type: String, props: Dictionary = {}) -> void:
	var node: Dictionary = {"type": type, "size": "S", "count": 1,
		"config": {}, "position": [0.0, 0.0]}
	node.merge(props, true)
	nodes[id] = node
	version += 1


func remove_node(id: String) -> void:
	nodes.erase(id)
	for i in range(edges.size() - 1, -1, -1):
		if edges[i][0] == id or edges[i][1] == id:
			edges.remove_at(i)
	version += 1


func add_edge(from_id: String, to_id: String) -> String:
	if not nodes.has(from_id) or not nodes.has(to_id):
		return "Unknown node"
	if from_id == to_id:
		return "Self loop"
	for e in edges:
		if e[0] == from_id and e[1] == to_id:
			return "Duplicate edge"
	if nodes[to_id]["type"] == "db":
		for e in edges:
			if nodes[e[1]]["type"] == "db" and e[1] != to_id:
				return "Only one primary database can take writes"
	edges.append([from_id, to_id])
	if topo_order().size() != nodes.size():
		edges.pop_back()
		return "Cycle"
	version += 1
	return ""


func remove_edge(from_id: String, to_id: String) -> void:
	for i in edges.size():
		if edges[i][0] == from_id and edges[i][1] == to_id:
			edges.remove_at(i)
			version += 1
			return


func downstream(id: String) -> Array[String]:
	_ensure_neighbors()
	if not _down.has(id):
		var none: Array[String] = []
		return none
	return _down[id]  # shared cache: callers must not modify it


func upstream(id: String) -> Array[String]:
	_ensure_neighbors()
	if not _up.has(id):
		var none: Array[String] = []
		return none
	return _up[id]  # shared cache: callers must not modify it


func clear() -> void:
	nodes.clear()
	edges.clear()
	version += 1


func topo_order() -> Array[String]:
	# Kahn's algorithm; ties broken by node insertion order (Dictionary order).
	# Scans edges directly: add_edge calls this mid-edit, so the caches
	# may be stale while version has not been bumped yet.
	var indeg: Dictionary = {}
	for id in nodes:
		indeg[id] = 0
	for e in edges:
		indeg[e[1]] = int(indeg[e[1]]) + 1
	var order: Array[String] = []
	var done: Dictionary = {}
	while order.size() < nodes.size():
		var found := false
		for id in nodes:
			if done.has(id) or int(indeg[id]) > 0:
				continue
			order.append(id)
			done[id] = true
			for e in edges:
				if e[0] == id:
					indeg[e[1]] = int(indeg[e[1]]) - 1
			found = true
			break
		if not found:
			break  # cycle: no zero-indegree source left
	return order


func to_dict() -> Dictionary:
	return {"version": 1, "nodes": nodes.duplicate(true),
		"edges": edges.duplicate(true)}


static func from_dict(d: Dictionary) -> Design:
	var des := Design.new()
	var raw_nodes: Dictionary = d.get("nodes", {})
	for id in raw_nodes:
		var raw: Dictionary = raw_nodes[id]
		var props: Dictionary = raw.duplicate(true)
		props["count"] = int(props.get("count", 1))  # JSON turns ints into floats
		des.add_node(str(id), str(raw.get("type", "")), props)
	for e in d.get("edges", []):
		des.edges.append([str(e[0]), str(e[1])])
	if not des.edges.is_empty():
		des.version += 1  # direct appends still count as a graph change
	return des


func duplicate_design() -> Design:
	return Design.from_dict(to_dict())


func _ensure_neighbors() -> void:
	# Rebuild both neighbor maps in one pass over edges, keeping edge
	# order and no duplicates; only runs after a version bump.
	if _cached_version == version:
		return
	_down.clear()
	_up.clear()
	for e in edges:
		var from_id: String = str(e[0])
		var to_id: String = str(e[1])
		if _down.has(from_id):
			var down_list: Array[String] = _down[from_id]
			if not (to_id in down_list):
				down_list.append(to_id)
		else:
			var new_down: Array[String] = [to_id]
			_down[from_id] = new_down
		if _up.has(to_id):
			var up_list: Array[String] = _up[to_id]
			if not (from_id in up_list):
				up_list.append(from_id)
		else:
			var new_up: Array[String] = [from_id]
			_up[to_id] = new_up
	_cached_version = version
