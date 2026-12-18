extends GutTest
## DotLayer tests (docs/04-tech-stack.md §3): every dot lives in ONE
## MultiMeshInstance2D allocated once at MAX_DOTS, density follows edge rate,
## the total never exceeds the cap, and dots flow along their edge.


func _layer() -> DotLayer:
	var layer := DotLayer.new()
	add_child_autofree(layer)
	return layer


func _edge(from: Vector2, to: Vector2, rate: float) -> Dictionary:
	return {"from": from, "to": to, "rate": rate}


func test_density_follows_rate() -> void:
	var layer := _layer()
	layer.set_edges([
		_edge(Vector2.ZERO, Vector2.RIGHT, 100.0),
		_edge(Vector2.ZERO, Vector2.UP, 200.0),
	])
	assert_gt(layer.dots_on_edge(0), 0, "a busy edge gets dots")
	assert_eq(layer.dots_on_edge(1), 2 * layer.dots_on_edge(0),
		"double the rate gives double the dots")
	assert_eq(layer.multimesh.visible_instance_count,
		layer.dots_on_edge(0) + layer.dots_on_edge(1),
		"visible count is the sum of per-edge dots")


func test_dots_never_exceed_cap() -> void:
	var layer := _layer()
	var edges: Array = []
	for i in 50:
		edges.append(_edge(Vector2.ZERO, Vector2(1.0, float(i)), 100000.0))
	layer.set_edges(edges)
	assert_eq(layer.multimesh.visible_instance_count, DotLayer.MAX_DOTS,
		"5M req/s scales down to exactly the cap")
	assert_eq(layer.multimesh.instance_count, DotLayer.MAX_DOTS,
		"instances are allocated once, at the cap")
	# odd rates exercise the rounding path; still capped, slow edge visible.
	layer.set_edges([
		_edge(Vector2.ZERO, Vector2.RIGHT, 3000.0),
		_edge(Vector2.ZERO, Vector2.UP, 0.5),
	])
	assert_lte(layer.multimesh.visible_instance_count, DotLayer.MAX_DOTS,
		"rounding never pushes past the cap")
	assert_eq(layer.dots_on_edge(1), 1,
		"a slow edge next to a huge one still shows one dot")


func test_dots_move_along_edges() -> void:
	var layer := _layer()
	layer.set_edges([_edge(Vector2.ZERO, Vector2(100.0, 0.0), 10.0)])
	var before := layer.dot_position(0)
	layer._process(0.5)
	var after := layer.dot_position(0)
	assert_ne(before, after, "dots advance along the edge each frame")
	assert_true(after.x >= 0.0 and after.x <= 100.0 and after.y == 0.0,
		"dots stay on the segment between the edge endpoints")


func test_dots_follow_a_bent_path_at_even_speed() -> void:
	var layer := _layer()
	layer.set_edges([{
		"from": Vector2.ZERO,
		"to": Vector2(100.0, 300.0),
		"rate": 1.0,
		"path": PackedVector2Array(
			[Vector2(0.0, 0.0), Vector2(100.0, 0.0), Vector2(100.0, 300.0)]),
	}])
	assert_eq(layer.dots_on_edge(0), 1, "the busy edge shows one dot")
	layer._time = 0.0
	assert_almost_eq(layer.dot_position(0), Vector2(0.0, 0.0), Vector2(0.1, 0.1),
		"at time 0 the dot sits at the path start")
	layer._time = 0.25 / DotLayer._SPEED  # 100 of the 400 total length
	assert_almost_eq(layer.dot_position(0), Vector2(100.0, 0.0), Vector2(0.1, 0.1),
		"a quarter of the length lands exactly on the corner")
	layer._time = 0.5 / DotLayer._SPEED  # 200 of the 400 total length
	assert_almost_eq(layer.dot_position(0), Vector2(100.0, 100.0), Vector2(0.1, 0.1),
		"half the length lands 100 along the second leg, not on the chord")
