class_name TrafficCurve
extends RefCounted

## Traffic curve keyframes: [[tick, rate], ...], linearly interpolated and
## clamped at both ends (docs/03-simulation-model.md §2 "Traffic curves").


static func sample(curve: Array, tick: int) -> float:
	if curve.is_empty():
		return 0.0
	var t := float(tick)
	if t <= float(curve[0][0]):
		return float(curve[0][1])
	for i in range(1, curve.size()):
		if t <= float(curve[i][0]):
			var span: float = maxf(float(curve[i][0]) - float(curve[i - 1][0]), 1.0)
			return lerpf(float(curve[i - 1][1]), float(curve[i][1]),
				(t - float(curve[i - 1][0])) / span)
	return float(curve[curve.size() - 1][1])
