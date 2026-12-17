class_name RunView
extends Control
## Live run screen (docs/03-simulation-model.md §1): drives a Simulator from
## a SimClock in _process and emits every resulting Snapshot. 1x/4x buttons
## set the clock's speed; the run stops at the level's "length" ticks.

signal snapshot_ready(snapshot: Snapshot)

var _clock := SimClock.new()
var _sim: Simulator
var _length: int = 0
var _done: bool = false  # run finished; _process must never step again
var _edges: Array = []  # {from, to, rate, key} fed to the dot layer each tick
var _node_widgets: Dictionary = {}  # id -> ComponentNode shown during the run

@onready var _dots: DotLayer = $Dots
@onready var _hud: RunHud = $Hud


func _ready() -> void:
	$Controls/Speed1x.pressed.connect(_on_speed_pressed.bind(1.0))
	$Controls/Speed4x.pressed.connect(_on_speed_pressed.bind(4.0))
	set_process(false)
	if PerfProbe.enabled():  # perf mode (item 010 AC2): 2,000 dots + frame log
		_dots.force_dots = PerfProbe.PERF_DOTS
		var probe := PerfProbe.new()
		probe.layer = _dots
		add_child(probe)


func start(design: Design, level: Dictionary, rng_seed: int) -> void:
	_sim = Simulator.new(design, level, rng_seed)
	_length = int(level.get("length", 0))
	_clock = SimClock.new()
	_done = false
	_edges = _graph_edges(design)
	_dots.set_edges(_edges)
	_spawn_nodes(design)
	set_process(true)


func _process(delta: float) -> void:
	if _done:
		return  # stopped at length: inspect-only, never step past the end (§1)
	var snap: Snapshot
	for _i in _clock.advance(delta):
		snap = _sim.step()
		if _length > 0 and snap.tick + 1 >= _length:
			_done = true
			set_process(false)  # run finished, inspect-only from here
			break
	if snap != null:
		_update_dots(snap)
		_update_nodes(snap)
		_hud.show_snapshot(snap, _length)
		snapshot_ready.emit(snap)


func finished() -> bool:
	return _done  # main polls this to move build -> run -> result


func _on_speed_pressed(value: float) -> void:
	_clock.speed = value


## Graph geometry for the dot layer: positions come from the design, rates
## are filled in from each snapshot ("from>to" -> req/s).
func _graph_edges(design: Design) -> Array:
	var out: Array = []
	for e in design.edges:
		var pa: Array = design.nodes[e[0]]["position"]
		var pb: Array = design.nodes[e[1]]["position"]
		out.append({"from": Vector2(float(pa[0]), float(pa[1])),
			"to": Vector2(float(pb[0]), float(pb[1])),
			"rate": 0.0, "key": "%s>%s" % [e[0], e[1]]})
	return out


func _update_dots(snap: Snapshot) -> void:
	for e in _edges:
		e["rate"] = float(snap.edges.get(e["key"], 0.0))
	_dots.set_edges(_edges)


## One ComponentNode per design node, placed at its design position; the
## snapshot tints them (design is fixed for a run, so spawn once at start).
func _spawn_nodes(design: Design) -> void:
	for w in _node_widgets.values():
		w.queue_free()
	_node_widgets = {}
	for id in design.nodes:
		var w := ComponentNode.new()
		w.setup(str(id), str(design.nodes[id]["type"]))
		w.add_server_pressed.connect(_on_add_server_pressed)
		w.set_running(true)  # app nodes offer "+ server" while the run lives
		var pos: Array = design.nodes[id]["position"]
		w.position = Vector2(float(pos[0]), float(pos[1]))
		$Nodes.add_child(w)
		_node_widgets[str(id)] = w


## Live operation (§1): the click is queued, the simulator applies and logs
## it at the start of the next step so the action log replays the run.
func _on_add_server_pressed(id: String) -> void:
	if _sim != null:
		_sim.queue_action({"kind": "add_app", "node": id})


func _update_nodes(snap: Snapshot) -> void:
	for id in snap.nodes:
		if _node_widgets.has(id):
			(_node_widgets[id] as ComponentNode).show_metrics(snap.nodes[id])
