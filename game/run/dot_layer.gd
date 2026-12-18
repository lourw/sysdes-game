class_name DotLayer
extends MultiMeshInstance2D
## Draws every traffic dot with ONE MultiMeshInstance2D (docs/04-tech-stack.md
## §3): never a node per dot.  Dots per edge are proportional to the edge's
## req/s; when the total would exceed MAX_DOTS everything scales down
## together, and an edge with traffic keeps at least one dot.  Dot placement
## is a visual phase only, never the sim's RNG.

const MAX_DOTS := 3000
const _SPEED := 0.4  # edge traversals per second, purely cosmetic
const _STEPS := 32  # path samples per edge: 33 points, 32 even length steps

## Perf mode (item 010 AC2): when > 0, set_edges shows exactly this many
## dots, split proportionally to rate, instead of the rate-scaled cap.
var force_dots := 0

var _edge_dots := PackedInt32Array()  # dots per edge, index-aligned with set_edges
var _paths: Array[PackedVector2Array] = []  # one resampled path per edge
var _dot_edge := PackedInt32Array()  # edge index per dot
var _phase := PackedFloat32Array()  # start offset in [0, 1) per dot
var _time := 0.0


func _ready() -> void:
	var mesh := QuadMesh.new()
	mesh.size = Vector2(4.0, 4.0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_2D
	mm.mesh = mesh
	mm.instance_count = MAX_DOTS  # allocate once, never reallocated
	mm.visible_instance_count = 0
	multimesh = mm


## edges: [{from: Vector2, to: Vector2, rate: float, path?: PackedVector2Array}, ...]
## An edge's optional `path` is the polyline its dots follow; without it the
## dots travel the straight [from, to] segment.
func set_edges(edges: Array) -> void:
	var rates := PackedFloat32Array()
	var total := 0.0
	var active := 0
	for i in edges.size():
		var e: Dictionary = edges[i]
		var r: float = maxf(float(e.get("rate", 0.0)), 0.0)
		rates.append(r)
		total += r
		if r > 0.0:
			active += 1
	_edge_dots.resize(edges.size())
	_edge_dots.fill(0)
	var visible := 0
	if force_dots > 0 and total > 0.0:
		visible = _apportion(rates, total, force_dots)
	else:
		var scale := minf(1.0, float(MAX_DOTS) / total) if total > 0.0 else 0.0
		while scale > 0.0:
			var sum := 0
			for i in edges.size():
				var n: int = int(round(rates[i] * scale))
				if active <= MAX_DOTS and rates[i] > 0.0:
					n = maxi(n, 1)  # traffic always shows at least one dot
				_edge_dots[i] = n
				sum += n
			if sum <= MAX_DOTS:
				visible = sum
				break
			scale *= float(MAX_DOTS) / float(sum) * 0.999
	_paths.clear()
	for i in edges.size():
		var e: Dictionary = edges[i]
		var points: PackedVector2Array = e.get("path", PackedVector2Array())
		if points.is_empty():
			var from: Vector2 = e.get("from", Vector2.ZERO)
			var to: Vector2 = e.get("to", Vector2.ZERO)
			points = PackedVector2Array([from, to])
		_paths.append(_resample(points))
	_dot_edge.resize(visible)
	_phase.resize(visible)
	var d := 0
	for i in edges.size():
		for k in _edge_dots[i]:
			_dot_edge[d] = i
			_phase[d] = fmod(d * 0.618033988749895, 1.0)  # golden-ratio spread
			d += 1
	if multimesh != null:
		multimesh.visible_instance_count = visible


func dots_on_edge(index: int) -> int:
	return _edge_dots[index] if index >= 0 and index < _edge_dots.size() else 0


## Replace edge `index`'s path with `points` without rebuilding the dots.
## Called every frame as wires bend or nodes move; the dots pick the new
## path up on their next position update.
func set_path(index: int, points: PackedVector2Array) -> void:
	if index < 0 or index >= _paths.size() or points.is_empty():
		return
	_paths[index] = _resample(points)


func visible_dots() -> int:
	return multimesh.visible_instance_count if multimesh != null else 0


## Largest-remainder apportionment: fills _edge_dots so the entries sum to
## exactly target, split proportionally to rate (zero-rate edges get none).
func _apportion(rates: PackedFloat32Array, total: float, target: int) -> int:
	var left := target
	for i in rates.size():
		var n: int = int(rates[i] * float(target) / total)
		_edge_dots[i] = n
		left -= n
	while left > 0:  # hand the rounding remainders to the largest fractions
		var best := 0
		var best_frac := -1.0
		for i in rates.size():
			var frac: float = rates[i] * float(target) / total - float(_edge_dots[i])
			if frac > best_frac:
				best_frac = frac
				best = i
		_edge_dots[best] += 1
		left -= 1
	return target


## Resample a polyline to _STEPS + 1 points evenly spaced by length along it,
## so placing a dot is a constant-time lookup and speed along the path is even.
## A zero-length path collapses to _STEPS + 1 copies of its first point.
func _resample(points: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(_STEPS + 1)
	if points.is_empty():
		out.fill(Vector2.ZERO)
		return out
	var total := 0.0
	for i in points.size() - 1:
		total += points[i].distance_to(points[i + 1])
	if total <= 0.0:
		out.fill(points[0])
		return out
	var seg := 0
	var seg_len := points[0].distance_to(points[1])
	var seg_start := 0.0  # accumulated length at the start of the current segment
	for i in _STEPS + 1:
		var target := total * float(i) / float(_STEPS)
		while seg < points.size() - 2 and seg_start + seg_len < target:
			seg_start += seg_len
			seg += 1
			seg_len = points[seg].distance_to(points[seg + 1])
		var f := 0.0 if seg_len <= 0.0 else clampf((target - seg_start) / seg_len, 0.0, 1.0)
		out[i] = points[seg].lerp(points[seg + 1], f)
	return out


func _process(delta: float) -> void:
	if multimesh == null or multimesh.visible_instance_count == 0:
		return
	_time += delta
	for d in multimesh.visible_instance_count:
		multimesh.set_instance_transform_2d(d, Transform2D(0.0, dot_position(d)))


## Current on-screen position of dot i, flowing along its edge's path.
func dot_position(index: int) -> Vector2:
	if index < 0 or index >= _dot_edge.size():
		return Vector2.INF
	var path: PackedVector2Array = _paths[_dot_edge[index]]
	var t := fmod(_phase[index] + _time * _SPEED, 1.0)
	var step: float = t * float(_STEPS)
	var i: int = mini(int(step), _STEPS - 1)
	return path[i].lerp(path[i + 1], step - float(i))
