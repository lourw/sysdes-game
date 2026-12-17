extends GutTest
## RunView smoke test: the scene compiles and instantiates, start() drives
## the sim from _process and emits snapshot_ready, the run stops at the
## level's length, and the 1x/4x buttons set the clock's speed.


func _view() -> RunView:
	var scene := load("res://game/run/run_view.tscn") as PackedScene
	var view := scene.instantiate() as RunView
	assert_not_null(view, "run_view.tscn instantiates a RunView")
	add_child_autofree(view)
	return view


func _design() -> Design:
	var design := Design.new()
	design.add_node("client_1", "client")
	design.add_node("app_1", "app")
	design.add_edge("client_1", "app_1")
	return design


func test_start_emits_snapshots_and_stops_at_length() -> void:
	var view := _view()
	var snaps: Array = []
	view.snapshot_ready.connect(func(s: Snapshot) -> void: snaps.append(s))
	view.start(_design(), {"length": 3}, 7)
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


func test_speed_buttons_set_clock_speed() -> void:
	var view := _view()
	view.start(_design(), {"length": 0}, 7)
	(view.get_node("Controls/Speed4x") as Button).pressed.emit()
	assert_eq(view._clock.speed, 4.0, "the 4x button sets 4x")
	(view.get_node("Controls/Speed1x") as Button).pressed.emit()
	assert_eq(view._clock.speed, 1.0, "the 1x button sets 1x")
