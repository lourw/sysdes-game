class_name Smoke
extends Node
## Smoke mode (item 096 AC1): enabled with `--smoke` in the user args or, on
## web, `smoke=1` in `window.location.search`. While enabled it prints
## `smoke: <json>` whenever the report changes: the game's state plus the
## viewport positions of every visible, enabled button and port, so a browser
## test can find and click them. It never presses, wires or launches itself.

const LEVEL_TICKS := 60  # level length in smoke mode, so a browser run ends soon

var main: Main

var _last := ""


static func enabled() -> bool:
	if "--smoke" in OS.get_cmdline_user_args():
		return true
	if OS.has_feature("web"):
		var search := String(JavaScriptBridge.eval("window.location.search", true))
		return "smoke=1" in search
	return false


func _process(_delta: float) -> void:
	if main == null:
		return
	var line := "smoke: " + JSON.stringify(report())
	if line == _last:
		return
	_last = line
	print(line)


## `state` plus `targets`: a map from name to [x, y] in viewport coords —
## `add_<type>` palette buttons, `launch`, `retry`, and `<id>.in` / `<id>.out`
## component ports. Only what is visible and enabled.
func report() -> Dictionary:
	var targets := {}
	_button(targets, "launch", main._launch)
	_button(targets, "retry", main.get_node("Result/Panel/Box/Retry") as Button)
	for type: String in BuildView.TYPES:
		_button(targets, "add_" + type,
			main.get_node("BuildView/Layout/Palette/" + type) as Button)
	var graph := main.get_node("BuildView/Layout/Graph") as GraphEdit
	for child in graph.get_children():
		var node := child as ComponentNode
		if node == null or not node.is_visible_in_tree():
			continue
		if node.get_input_port_count() > 0:
			targets[node.comp_id + ".in"] = \
				_at(node.global_position + node.get_input_port_position(0))
		if node.get_output_port_count() > 0:
			targets[node.comp_id + ".out"] = \
				_at(node.global_position + node.get_output_port_position(0))
	return {"state": main.state, "targets": targets}


func _button(targets: Dictionary, target_name: String, button: Button) -> void:
	if button == null or button.disabled or not button.is_visible_in_tree():
		return
	targets[target_name] = _at(button.get_global_rect().get_center())


func _at(pos: Vector2) -> Array:
	return [pos.x, pos.y]
