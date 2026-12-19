class_name RunView
extends Control
## Live run overlay (docs/03-simulation-model.md §1): drives a Simulator from
## a SimClock in _process and emits every resulting Snapshot on top of the
## player's own build canvas. 1x/4x buttons set the clock's speed; the run
## stops at the level's "length" ticks.

signal snapshot_ready(snapshot: Snapshot)

var _clock := SimClock.new()
var _sim: Simulator
var _canvas: BuildView  # the run happens on the player's build canvas
var _length: int = 0
var _done: bool = false  # run finished; _process must never step again
var _edges: Array = []  # {from_id, to_id, rate, key, path} fed to the dots

@onready var _clip: Control = $Clip
@onready var _dots: DotLayer = $Clip/Dots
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


func start(canvas: BuildView, level: Dictionary, rng_seed: int) -> void:
	_canvas = canvas
	var design: Design = canvas.design
	_sim = Simulator.new(design, level, rng_seed)
	_length = int(level.get("length", 0))
	_clock = SimClock.new()
	_done = false
	_edges = _graph_edges(design)
	_follow_wires()  # seed each edge's path before the dots are built
	_dots.set_edges(_edges)
	for id in design.nodes:
		var node := canvas.component(str(id))
		if node != null:
			if not node.add_server_pressed.is_connected(_on_add_server_pressed):
				node.add_server_pressed.connect(_on_add_server_pressed)
	_set_nodes_running(true)  # app nodes offer "+ server" while the run lives
	set_process(true)


func _process(delta: float) -> void:
	_follow_wires()  # dots stay on the wires the player pans, zooms and bends
	if _done:
		return  # stopped at length: inspect-only, never step past the end (§1)
	var snap: Snapshot
	for _i in _clock.advance(delta):
		snap = _sim.step()
		snapshot_ready.emit(snap)  # every tick reaches listeners, even in one frame
		if _length > 0 and snap.tick + 1 >= _length:
			_done = true
			set_process(false)  # run finished, inspect-only from here
			_set_nodes_running(false)  # the canvas leaves run mode with the run
			_edges = []
			_dots.set_edges([])  # a finished run shows no traffic dots
			break
	if snap != null:
		# Canvas, dots and HUD refresh once per frame, from the latest tick.
		_update_dots(snap)
		_update_nodes(snap)
		_hud.show_snapshot(snap, _length)


func finished() -> bool:
	return _done  # main polls this to move build -> run -> result


func _on_speed_pressed(value: float) -> void:
	_clock.speed = value


## Graph geometry for the dot layer: node ids so each edge can find its wire
## on the canvas, rates filled in from each snapshot ("from>to" -> req/s),
## and `path`, the wire's points as drawn (kept fresh by _follow_wires).
func _graph_edges(design: Design) -> Array:
	var out: Array = []
	for e in design.edges:
		out.append({"from_id": str(e[0]), "to_id": str(e[1]),
			"rate": 0.0, "key": "%s>%s" % [e[0], e[1]],
			"path": PackedVector2Array()})
	return out


## Glue the dots to the wires the player sees: the clip matches the canvas
## rect and every edge's path is the wire exactly as GraphEdit draws it now,
## so panning, zooming and dragging nodes never leaves dots behind.
func _follow_wires() -> void:
	var rect: Rect2 = _canvas.canvas_rect()
	_clip.global_position = rect.position
	_clip.size = rect.size
	for i in _edges.size():
		var e: Dictionary = _edges[i]
		var points: PackedVector2Array = _canvas.wire_points(
			str(e["from_id"]), str(e["to_id"]))
		if points.is_empty():
			continue  # a missing node mid-frame: keep the last good path
		e["path"] = points
		_dots.set_path(i, points)


func _update_dots(snap: Snapshot) -> void:
	for e in _edges:
		e["rate"] = float(snap.edges.get(e["key"], 0.0))
	_dots.set_edges(_edges)


## Run mode on the player's own canvas nodes (AC1): app nodes show "+ server"
## while the run lives and give it back when the run ends.
func _set_nodes_running(running: bool) -> void:
	for id in _canvas.design.nodes:
		var node := _canvas.component(str(id))
		if node != null:
			node.set_running(running)


## Live operation (§1): the click is queued, the simulator applies and logs
## it at the start of the next step so the action log replays the run.
func _on_add_server_pressed(id: String) -> void:
	if _sim != null:
		_sim.queue_action({"kind": "add_app", "node": id})


func _update_nodes(snap: Snapshot) -> void:
	for id in snap.nodes:
		var node := _canvas.component(str(id))
		if node != null:
			node.show_metrics(snap.nodes[id])
