class_name Health
extends RefCounted
## Traffic-light health of one node during a run (docs/05 MVP run view):
## utilization (rho) below 0.7 is ok, below 0.95 warn, else bad; an
## explicitly unhealthy node is always bad. Each state pairs a color with an
## icon so the signal isn't color-only.

const COLORS := {
	"ok": Color(0.45, 0.75, 0.45),
	"warn": Color(0.95, 0.8, 0.35),
	"bad": Color(0.9, 0.45, 0.4),
}
const ICONS := {"ok": "✓", "warn": "⚠", "bad": "✕"}


static func state(rho: float, healthy: bool) -> String:
	if not healthy:
		return "bad"
	if rho < 0.7:
		return "ok"
	if rho < 0.95:
		return "warn"
	return "bad"
