class_name ComponentNode
extends GraphNode
## One component on the editor canvas. The Design entry with the same id is
## the source of truth; this node only mirrors it.


signal count_changed(id: String, count: int)
signal add_server_pressed(id: String)

const MIN_COUNT := 1
const MAX_COUNT := 20

var comp_id: String = ""
var comp_type: String = ""

var _count: int = MIN_COUNT
var _count_label: Label
var _metrics_label: Label
var _add_server: Button
var _minus: Button
var _plus: Button


func setup(id: String, type: String) -> void:
	comp_id = id
	comp_type = type
	name = id
	title = type
	var label := Label.new()
	label.text = id
	add_child(label)
	if type == "app":
		_add_count_row()
	# Requests flow left to right: a client only sends, a db only receives.
	var has_in := type != "client"
	var has_out := type != "db"
	set_slot(0, has_in, 0, Color.GRAY, has_out, 0, Color.GRAY)


## Run view: tint by Health.state and show the state word plus utilization
## percent; the word is paired with the color so the signal isn't color-only.
## Appends " · N waiting" only when requests are queued, and " · booting Ns"
## while any servers are booting (from the snapshot's list).
func show_metrics(metrics: Dictionary) -> void:
	var rho := float(metrics.get("rho", 0.0))
	var st: String = Health.state(rho, bool(metrics.get("healthy", true)))
	self_modulate = Health.COLORS[st]
	if _metrics_label == null:
		_metrics_label = Label.new()
		_metrics_label.name = "Metrics"
		add_child(_metrics_label)
	_metrics_label.text = "%s %d%%" % [Health.WORDS[st], roundi(100.0 * rho)]
	var backlog := int(metrics.get("backlog", 0.0))
	if backlog > 0:
		_metrics_label.text += " · %d waiting" % backlog
	var booting: Array = metrics.get("booting", [])
	if not booting.is_empty():
		_metrics_label.text += " · booting %ds" % int(booting[0])
	# The CountRow label follows the live pool (AC5). Not set_count(): it
	# clamps to 20 and would overwrite the build-mode count.
	if _count_label != null and metrics.has("servers"):
		_count_label.text = str(int(metrics["servers"]))
	_metrics_label.visible = true


## Back to the build-mode look after a run (Retry): drop the health tint,
## hide the metrics label, and put the CountRow label back to the build-mode
## count, which show_metrics never touches (_count stays the design value).
func clear_metrics() -> void:
	self_modulate = Color.WHITE
	if _metrics_label != null:
		_metrics_label.visible = false
	set_count(_count)


## Run view: app nodes offer "+ server" during a run (docs/02-core-loop.md);
## the canvas in build mode never shows it. It joins CountRow and the - / +
## step back while running, so the node grows no taller and never covers the
## node placed 140 px below it.
func set_running(running: bool) -> void:
	if comp_type != "app":
		return
	if _add_server == null:
		_add_server = Button.new()
		_add_server.name = "AddServer"
		_add_server.text = "+ server"
		_add_server.pressed.connect(func() -> void: add_server_pressed.emit(comp_id))
		get_node("CountRow").add_child(_add_server)
	_add_server.visible = running
	_minus.visible = not running
	_plus.visible = not running


## Run lock: - / + only exist on app nodes; they stop working while a run is
## live. Other node types have nothing to disable.
func set_locked(locked: bool) -> void:
	if comp_type != "app":
		return
	_minus.disabled = locked
	_plus.disabled = locked


func set_count(count: int) -> void:
	_count = clampi(count, MIN_COUNT, MAX_COUNT)
	if _count_label != null:
		_count_label.text = str(_count)


func _add_count_row() -> void:
	var row := HBoxContainer.new()
	row.name = "CountRow"
	_minus = Button.new()
	_minus.name = "Minus"
	_minus.text = "-"
	_minus.pressed.connect(_on_step.bind(-1))
	_count_label = Label.new()
	_count_label.name = "Count"
	_count_label.text = str(_count)
	_plus = Button.new()
	_plus.name = "Plus"
	_plus.text = "+"
	_plus.pressed.connect(_on_step.bind(1))
	row.add_child(_minus)
	row.add_child(_count_label)
	row.add_child(_plus)
	add_child(row)


func _on_step(delta: int) -> void:
	var next := clampi(_count + delta, MIN_COUNT, MAX_COUNT)
	if next == _count:
		return
	set_count(next)
	count_changed.emit(comp_id, next)
