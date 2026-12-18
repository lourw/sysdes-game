class_name Release
extends RefCounted

## A deployable change with a performance effect (docs/02 "Why players deploy"),
## e.g. "v2.1 cuts CPU per request by 30%". Per-request CPU time scales by
## (1 - cpu_reduction), so the per-server service rate mu scales by its
## reciprocal 1/(1 - cpu_reduction) (docs/03:185, C = servers x mu).


var release_name: String = ""
var cpu_reduction: float = 0.0  # 0.3 = 30% less CPU per request


func _init(p_name: String = "", p_cpu_reduction: float = 0.0) -> void:
	release_name = p_name
	cpu_reduction = p_cpu_reduction


## Build from the shape a deploy action's "release" key carries.
static func from_dict(d: Dictionary) -> Release:
	return Release.new(
		d.get("name", "") as String,
		d.get("cpu_reduction", 0.0) as float
	)


func mu_multiplier() -> float:
	return 1.0 / (1.0 - cpu_reduction)


func apply_to(model: NodeModel) -> void:
	model.mu *= mu_multiplier()


func undo() -> Release:
	## The inverse release: applying it multiplies mu by (1 - cpu_reduction),
	## exactly reversing apply_to (1 / (1 - (-r / (1 - r))) == 1 - r).
	return Release.new("undo:" + release_name,
		-cpu_reduction / (1.0 - cpu_reduction))
