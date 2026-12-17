class_name Main
extends Control
## The playable loop (docs/05-mvp-scope.md): build -> run -> result.
## Launch opens only when the design has a path from Client to DB; when
## the run reaches the level's length the result panel shows pass or fail.

const LEVEL_PATH := "res://data/levels/sourdough_slice.json"
const DEFAULT_SEED := 7

var state: String = "build"
var level: Dictionary = {}

var _build: BuildView
var _run: RunView
var _launch: Button
var _result: Control
var _verdict: Label
var _reason: Label
var _cash: Label
var _snapshots: Array = []


func _ready() -> void:
	level = JSON.parse_string(FileAccess.get_file_as_string(LEVEL_PATH))
	_build = $BuildView
	_run = $RunView
	_launch = $Launch
	_result = $Result
	_verdict = $Result/Panel/Box/Verdict
	_reason = $Result/Panel/Box/Reason
	_cash = $Result/Panel/Box/Cash
	_run.visible = false
	_result.visible = false
	_launch.pressed.connect(_on_launch_pressed)
	$Result/Panel/Box/Retry.pressed.connect(_on_retry_pressed)
	_build.design_changed.connect(_on_design_changed)
	_build.add_component("client")  # every design starts with its client
	_run.snapshot_ready.connect(func(s: Snapshot) -> void: _snapshots.append(s))
	_on_design_changed()


func _process(_delta: float) -> void:
	if state == "run" and _run.finished():
		_finish()


func _on_launch_pressed() -> void:
	if _launch.disabled:
		return
	_snapshots.clear()
	_set_state("run")
	_run.start(_build.design, level, DEFAULT_SEED)


func _finish() -> void:
	var res := SliceResult.evaluate(_snapshots, level)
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
	_build.reset_canvas()
	_result.visible = false
	_set_state("build")


func _on_design_changed() -> void:
	_launch.disabled = state != "build" or not _has_path("client", "db")


func _set_state(next: String) -> void:
	state = next
	_build.visible = next == "build"
	_build.set_locked(next != "build")  # the graph is frozen during a run
	_run.visible = next == "run"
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
