class_name Main
extends Control
## The playable loop (docs/05-mvp-scope.md): build -> run -> result.
## Launch opens only when the design has a path from Client to DB; when
## the run reaches the level's length the result panel shows pass or fail.

const LEVEL_PATH := "res://data/levels/sourdough_slice.json"
const DEFAULT_SEED := 7

var state: String = "build"
var level: Dictionary = {}

## Where the design is autosaved; "" turns saving off. Headless runs (tests)
## never touch a player's save. Settable before the node enters the tree.
var save_path: String = "" if DisplayServer.get_name() == "headless" \
	else "user://design_%s.json" % LEVEL_PATH.get_file().get_basename()

var _build: BuildView
var _run: RunView
var _launch: Button
var _result: Control
var _verdict: Label
var _reason: Label
var _cash: Label
var _snapshots: Array = []
var _save_timer: Timer
var _last_saved: String = ""  # last text written to save_path, to skip no-op saves


func _ready() -> void:
	level = JSON.parse_string(FileAccess.get_file_as_string(LEVEL_PATH))
	_build = $BuildView
	_run = $RunView
	_launch = $Launch
	# Launch lives at the end of the canvas toolbar, behind a separator,
	# not floating over the screen. Reparented here so the scene file
	# keeps it simple; the _launch field is the only way to reach it now.
	var toolbar := (_build.get_node("Layout/Graph") as GraphEdit).get_menu_hbox()
	toolbar.add_child(VSeparator.new())
	_launch.reparent(toolbar, false)
	_launch.custom_minimum_size.x = 80.0  # wider than the icon buttons
	_launch.add_theme_color_override("font_color", Color(0.95, 0.8, 0.35))
	_result = $Result
	_verdict = $Result/Panel/Box/Verdict
	_reason = $Result/Panel/Box/Reason
	_cash = $Result/Panel/Box/Cash
	_run.visible = false
	_result.visible = false
	_launch.pressed.connect(_on_launch_pressed)
	$Result/Panel/Box/Retry.pressed.connect(_on_retry_pressed)
	_build.design_changed.connect(_on_design_changed)
	var saved: Design = DesignStore.read(save_path) if save_path != "" else null
	if saved != null and not saved.nodes.is_empty():
		_build.show_design(saved)  # page refresh: the canvas comes back as it was
		_last_saved = DesignStore.encode(saved)  # restoring must not rewrite the file
	else:
		_build.add_component("client")  # every design starts with its client
	_run.snapshot_ready.connect(func(s: Snapshot) -> void: _snapshots.append(s))
	_on_design_changed()
	# Autosave tick: polls the encoded design, so moves and count changes
	# (which emit no signal) are saved too.
	_save_timer = Timer.new()
	_save_timer.wait_time = 0.5
	_save_timer.autostart = true
	_save_timer.timeout.connect(_save_design)
	add_child(_save_timer)
	if Smoke.enabled():  # item 096: a browser test reads the reported positions
		var smoke := Smoke.new()
		smoke.main = self
		add_child(smoke)
		level["length"] = Smoke.LEVEL_TICKS  # short enough for the browser to finish


## Write the design when it changed since the last write. Silent while a
## run is live or when save_path is empty (saving off).
func _save_design() -> void:
	if save_path == "" or state != "build":
		return
	var text: String = DesignStore.encode(_build.design)
	if text == _last_saved:
		return
	if DesignStore.write(save_path, text):
		_last_saved = text


func _process(_delta: float) -> void:
	if state == "run" and _run.finished():
		_finish()


func _on_launch_pressed() -> void:
	if _launch.disabled:
		return
	_save_design()  # keep the design that earned this run
	_snapshots.clear()
	_set_state("run")
	_run.start(_build, level, DEFAULT_SEED)


func _finish() -> void:
	var res := Scorer.evaluate(_snapshots, level)
	_set_state("result")
	_verdict.text = "Pass" if bool(res["passed"]) else "Fail"
	_reason.text = str(res["reason"])
	var final_cash := 0.0
	if not _snapshots.is_empty():
		final_cash = float(_snapshots[_snapshots.size() - 1].cash)
	_cash.text = "Final cash: $%.2f" % [final_cash]
	_result.visible = true
	_result.move_to_front()


func _on_retry_pressed() -> void:
	_result.visible = false
	_build.clear_metrics()  # the canvas returns to its build-mode look
	_set_state("build")


func _on_design_changed() -> void:
	_launch.disabled = state != "build" or not _has_path("client", "db")
	if _launch.disabled:
		_launch.tooltip_text = "Connect a client to a db to launch"
	else:
		_launch.tooltip_text = ""


func _set_state(next: String) -> void:
	state = next
	_build.set_locked(next != "build")  # the graph is frozen during a run
	_run.visible = next != "build"  # the run and result stay on the canvas
	_launch.visible = next == "build"
	_on_design_changed()


## True when requests can travel from any node of `from_type` to any node
## of `to_type` (breadth-first from every `from_type` node over the edges).
func _has_path(from_type: String, to_type: String) -> bool:
	var seen: Array[String] = []
	var queue: Array[String] = []
	for id in _build.design.nodes:
		if str(_build.design.nodes[id]["type"]) == from_type:
			seen.append(str(id))
			queue.append(str(id))
	while not queue.is_empty():
		var id: String = String(queue.pop_front())
		if str(_build.design.nodes[id]["type"]) == to_type:
			return true
		for next in _build.design.downstream(id):
			if not (str(next) in seen):
				seen.append(str(next))
				queue.append(str(next))
	return false
