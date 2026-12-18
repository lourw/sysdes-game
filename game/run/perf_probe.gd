class_name PerfProbe
extends Label
## Perf mode (item 010 AC2): enabled with `--perf` in the user args or, on
## web, `perf=1` in `window.location.search`. Collects frame deltas and every
## 5 seconds prints `perf: avg X ms, worst Y ms, dots N` and shows the same
## line in a corner label. Chrome steps: docs/04-tech-stack.md.

const INTERVAL := 5.0
const PERF_DOTS := 2000  # dot count forced on the DotLayer in perf mode

var layer: DotLayer  # the dot layer whose visible count gets reported

var _sum := 0.0  # frame ms over the window
var _worst := 0.0
var _count := 0
var _elapsed := 0.0


static func enabled() -> bool:
	if "--perf" in OS.get_cmdline_user_args():
		return true
	if OS.has_feature("web"):
		var search := String(JavaScriptBridge.eval("window.location.search", true))
		return "perf=1" in search
	return false


func _ready() -> void:
	position = Vector2(156.0, 56.0)  # clear of the palette and canvas toolbar
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_color_override("font_color", Color.WHITE)


func _process(delta: float) -> void:
	record(delta)


## One frame's delta in seconds; reports and resets once the window closes.
func record(delta: float) -> void:
	var ms := delta * 1000.0
	_sum += ms
	_worst = maxf(_worst, ms)
	_count += 1
	_elapsed += delta
	if _elapsed < INTERVAL:
		return
	var dots := layer.visible_dots() if layer != null else 0
	var line := "perf: avg %.2f ms, worst %.2f ms, dots %d" % [
		_sum / float(_count), _worst, dots]
	print(line)
	text = line
	_sum = 0.0
	_worst = 0.0
	_count = 0
	_elapsed = 0.0
