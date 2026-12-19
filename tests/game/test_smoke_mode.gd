extends GutTest
## Smoke mode (item 096 AC1): report() lists the state and the viewport
## positions of every visible, enabled button and port; a real mouse can
## drive the whole game from those positions alone. Off by default.

const PlayerInput := preload("res://tests/helpers/player_input.gd")


## GUT's own output panel covers the right half of the screen in the runner
## and swallows pushed clicks there; the web build has no such overlay, so
## hide it while a test drives the game with real input.
func _gut_layer_hidden() -> void:
	var gut_layer := get_node_or_null("/root/GutRunner/GutLayer") as CanvasLayer
	if gut_layer != null:
		gut_layer.visible = false


func _main() -> Main:
	var scene := load("res://game/main.tscn") as PackedScene
	var m := scene.instantiate() as Main
	add_child_autofree(m)
	return m


func _pos(report: Dictionary, target: String) -> Vector2:
	var at: Array = report["targets"][target]
	return Vector2(float(at[0]), float(at[1]))


func test_reported_positions_work_with_a_real_mouse() -> void:
	_gut_layer_hidden()
	var m := _main()
	var smoke := Smoke.new()
	smoke.main = m
	m.add_child(smoke)
	await wait_process_frames(3)
	var viewport := get_viewport()

	var report := smoke.report()
	assert_eq(str(report["state"]), "build", "the report names the state")
	assert_false((report["targets"] as Dictionary).has("launch"),
		"a disabled launch button is not reported")
	PlayerInput.click(viewport, _pos(report, "add_app"))
	await wait_process_frames(3)
	report = smoke.report()
	PlayerInput.click(viewport, _pos(report, "add_db"))
	await wait_process_frames(3)

	report = smoke.report()  # app_1 and db_1 now show their ports
	PlayerInput.drag(viewport, _pos(report, "client_1.out"), _pos(report, "app_1.in"))
	await wait_process_frames(3)
	report = smoke.report()
	PlayerInput.drag(viewport, _pos(report, "app_1.out"), _pos(report, "db_1.in"))
	await wait_process_frames(3)

	report = smoke.report()
	assert_true((report["targets"] as Dictionary).has("launch"),
		"launch is reported once a Client→DB path opens it")
	PlayerInput.click(viewport, _pos(report, "launch"))
	await wait_process_frames(3)
	assert_eq(m.state, "run", "clicking the reported launch position starts the run")


func test_smoke_mode_is_off_by_default() -> void:
	var m := _main()
	await wait_process_frames(3)
	assert_false(Smoke.enabled(), "no --smoke flag and no web page: off")
	assert_null(m.get_node_or_null("Smoke"), "a normal Main has no Smoke child")
