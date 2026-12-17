class_name Traffic
extends RefCounted

## Client traffic: samples the level's keyframe curve per tick and applies
## seeded gaussian noise (docs/03-simulation-model.md §2 "Traffic curves").


var _curve: Array
var _noise: float
var _rng := RandomNumberGenerator.new()


func _init(level: Dictionary, rng_seed: int) -> void:
	_curve = level.get("curve", [])
	_noise = float(level.get("noise", 0.0))
	_rng.seed = rng_seed


func rate_at(tick: int) -> float:
	# docs/03 §2: curve value multiplied by 1 + noise × seeded_gaussian().
	return TrafficCurve.sample(_curve, tick) * (1.0 + _noise * _rng.randfn(0.0, 1.0))
