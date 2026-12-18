class_name Release
extends RefCounted

## A deployable change with a performance effect (docs/02 "Why players deploy"),
## e.g. "v2.1 cuts CPU per request by 30%". Per-request CPU time scales by
## (1 - cpu_reduction), so the per-server service rate mu scales by its
## reciprocal 1/(1 - cpu_reduction) (docs/03:185, C = servers x mu).


var release_name: String = ""
var cpu_reduction: float = 0.0  # 0.3 = 30% less CPU per request
var error_rate: float = 0.0  # fraction of requests on this version that fail
var patch: String = ""  # name of the security patch this release satisfies


func _init(p_name: String = "", p_cpu_reduction: float = 0.0,
		p_error_rate: float = 0.0, p_patch: String = "") -> void:
	release_name = p_name
	cpu_reduction = p_cpu_reduction
	error_rate = p_error_rate
	patch = p_patch


## Build from the shape a deploy action's "release" key carries.
static func from_dict(d: Dictionary) -> Release:
	return Release.new(
		d.get("name", "") as String,
		d.get("cpu_reduction", 0.0) as float,
		d.get("error_rate", 0.0) as float,
		d.get("patch", "") as String
	)


func mu_multiplier() -> float:
	return 1.0 / (1.0 - cpu_reduction)


func apply_to(model: NodeModel) -> void:
	model.mu *= mu_multiplier()
	# Set, not blend: undo() builds a Release whose error_rate is 0.0,
	# so applying an undo clears the rate (docs/03:301).
	model.error_rate = error_rate


func undo() -> Release:
	## The inverse release: applying it multiplies mu by (1 - cpu_reduction),
	## exactly reversing apply_to (1 / (1 - (-r / (1 - r))) == 1 - r).
	return Release.new("undo:" + release_name,
		-cpu_reduction / (1.0 - cpu_reduction))
