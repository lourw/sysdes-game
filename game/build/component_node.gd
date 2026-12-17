class_name ComponentNode
extends GraphNode
## One component on the editor canvas. The Design entry with the same id is
## the source of truth; this node only mirrors it.


signal count_changed(id: String, count: int)

const MIN_COUNT := 1
const MAX_COUNT := 20

var comp_id: String = ""
var comp_type: String = ""

var _count: int = MIN_COUNT
var _count_label: Label
var _metrics_label: Label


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


## Run view: tint by Health.state and show utilization percent + backlog,
## icon paired with the color so the signal isn't color-only.
func show_metrics(metrics: Dictionary) -> void:
	var rho := float(metrics.get("rho", 0.0))
	var st: String = Health.state(rho, bool(metrics.get("healthy", true)))
	self_modulate = Health.COLORS[st]
	if _metrics_label == null:
		_metrics_label = Label.new()
		_metrics_label.name = "Metrics"
		add_child(_metrics_label)
	_metrics_label.text = "%s %d%% q%d" % [
		Health.ICONS[st], roundi(100.0 * rho), int(metrics.get("backlog", 0.0))]


func set_count(count: int) -> void:
	_count = clampi(count, MIN_COUNT, MAX_COUNT)
	if _count_label != null:
		_count_label.text = str(_count)


func _add_count_row() -> void:
	var row := HBoxContainer.new()
	row.name = "CountRow"
	var minus := Button.new()
	minus.name = "Minus"
	minus.text = "-"
	minus.pressed.connect(_on_step.bind(-1))
	_count_label = Label.new()
	_count_label.name = "Count"
	_count_label.text = str(_count)
	var plus := Button.new()
	plus.name = "Plus"
	plus.text = "+"
	plus.pressed.connect(_on_step.bind(1))
	row.add_child(minus)
	row.add_child(_count_label)
	row.add_child(plus)
	add_child(row)


func _on_step(delta: int) -> void:
	var next := clampi(_count + delta, MIN_COUNT, MAX_COUNT)
	if next == _count:
		return
	set_count(next)
	count_changed.emit(comp_id, next)
