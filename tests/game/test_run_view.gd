extends GutTest
## RunView smoke test: the scene compiles and instantiates, start() drives
## the sim from _process and emits snapshot_ready, the run stops at the
## level's length, and the 1x/4x buttons set the clock's speed. The view is
## an overlay on the player's own BuildView canvas.

const PlayerInput := preload("res://tests/helpers/player_input.gd")


func _view() -> RunView:
	var scene := load("res://game/run/run_view.tscn") as PackedScene
	var view := scene.instantiate() as RunView
	assert_not_null(view, "run_view.tscn instantiates a RunView")
	add_child_autofree(view)
	return view


## The player's canvas: a client wired to an app, the wire drawn by dragging
## between the ports with real mouse events.
func _canvas() -> BuildView:
	var scene := load("res://game/build/build_view.tscn") as PackedScene
	var canvas := scene.instantiate() as BuildView
	add_child_autofree(canvas)
	canvas.add_component("client")
	canvas.add_component("app")
	var graph := canvas.get_node("Layout/Graph") as GraphEdit
	var client := graph.get_node("client_1") as ComponentNode
	var app := graph.get_node("app_1") as ComponentNode
	client.position_offset = Vector2(100, 150)
	app.position_offset = Vector2(400, 150)
	await wait_process_frames(3)
	PlayerInput.drag(get_viewport(),
		client.global_position + client.get_output_port_position(0),
		app.global_position + app.get_input_port_position(0))
	await wait_process_frames(2)
	assert_eq(canvas.design.edges.size(), 1, "the canvas holds a wired client and app")
	return canvas


func test_start_emits_snapshots_and_stops_at_length() -> void:
	var view := _view()
	var canvas := await _canvas()
	var snaps: Array = []
	view.snapshot_ready.connect(func(s: Snapshot) -> void: snaps.append(s))
	view.start(canvas, {"length": 3}, 7)
	assert_true(view.is_processing(), "start() turns the clock on")
	# Pump more frames than the run needs; a frame is 0.25 ticks at 1x, so
	# the first 3 steps can never overshoot the length of 3.
	for i in 20:
		view._process(0.05)
	assert_eq(snaps.size(), 3, "one snapshot per tick, exactly length ticks")
	assert_eq(snaps[0].tick, 0, "first snapshot is tick 0")
	assert_eq(snaps[2].tick, 2, "last snapshot is tick length-1")
	assert_false(view.is_processing(), "the view stops processing at length")
	view._process(0.05)
	assert_eq(snaps.size(), 3, "no steps after the run stopped")


func test_a_slow_frame_loses_no_ticks() -> void:
	var view := _view()
	var canvas := await _canvas()
	var snaps: Array = []
	view.snapshot_ready.connect(func(s: Snapshot) -> void: snaps.append(s))
	view.start(canvas, {"length": 12}, 7)
	# One 1s frame at 1x is 5 ticks (SimClock: 5 ticks/s, cap 20/call): every
	# tick stepped in the frame must emit its own snapshot, not just the last.
	view._process(1.0)
	var frame_ticks: Array = []
	for s in snaps:
		frame_ticks.append(s.tick)
	assert_eq(frame_ticks, [0, 1, 2, 3, 4], "a slow frame emits a snapshot per tick")
	view._process(1.0)
	view._process(1.0)
	var ticks: Array = []
	for s in snaps:
		ticks.append(s.tick)
	assert_eq(ticks, [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11],
		"across frames, every simulated tick 0-11 is emitted once, in order")
	assert_false(view.is_processing(), "the view stops processing at length")


func test_speed_buttons_set_clock_speed() -> void:
	var view := _view()
	var canvas := await _canvas()
	view.start(canvas, {"length": 0}, 7)
	(view.get_node("Controls/Speed4x") as Button).pressed.emit()
	assert_eq(view._clock.speed, 4.0, "the 4x button sets 4x")
	(view.get_node("Controls/Speed1x") as Button).pressed.emit()
	assert_eq(view._clock.speed, 1.0, "the 1x button sets 1x")
