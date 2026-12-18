class_name CanaryDeploy
extends Operation
## Canary deploy (docs/03:300, docs/02:130): the LB split becomes weighted
## 5% → 25% → 100% between old and new. One pool: the canary weight w blends
## the per-server μ between old and new, so capacity is exactly the weighted
## old/new split. Each stage lasts one boot window (docs/02:130's slowest
## strategy); the release lands fully at 100%, and it costs nothing extra.

const STAGE_TICKS := ProvisionOperation.TOTAL_TICKS  # one boot window (docs/02:116)

var _release: Release
var _mu_old: float = 0.0  # pool μ before the blend, to restore at 100%
var _err_old: float = 0.0  # pool error rate before the blend, to restore
var _stage: int = 0       # 0 = 5% stage, 1 = 25% stage
var _due: int = 0         # tick the current stage ends


func _init(node_id: String, release: Release) -> void:
	kind = "deploy"
	node = node_id
	phase = "canary_5"
	_release = release


func start(sim: Simulator) -> void:
	_mu_old = sim.mu_of(node)
	_err_old = sim.error_rate_of(node)
	_blend(sim, 0.05)
	progress = 0.05
	_due = sim.tick + STAGE_TICKS


func advance(sim: Simulator) -> void:
	if sim.tick < _due:
		return
	if _stage == 0:
		_stage = 1
		_blend(sim, 0.25)
		phase = "canary_25"
		progress = 0.25
		_due = sim.tick + STAGE_TICKS
		return
	sim.set_mu_value(node, _mu_old)  # restore first, so the landed μ is bit-exact
	sim.set_error_rate(node, _err_old)  # same for the error rate
	sim.apply_release(node, _release)
	phase = "in_rotation"
	progress = 1.0
	done = true


func boot_remaining(sim: Simulator) -> int:
	# Ticks until the release is fully in: this stage's rest, plus the
	# 25% stage still to come while we're at 5%.
	return _due - sim.tick + (STAGE_TICKS if _stage == 0 else 0)


func halt(sim: Simulator) -> void:
	# Halting at any stage returns all traffic to the old version
	# (docs/02:130-132): restore the pre-deploy μ and discard the release.
	# Nothing was charged, so there is nothing to un-bill.
	sim.set_mu_value(node, _mu_old)
	sim.set_error_rate(node, _err_old)
	phase = "halted"
	progress = 0.0
	done = true


func _blend(sim: Simulator, w: float) -> void:
	# Weighted old/new split as a blended per-server μ (docs/03:300).
	sim.set_mu_value(node, _mu_old * (1.0 + w * (_release.mu_multiplier() - 1.0)))
	# Same weighted split for the error rate (docs/03:300-301): a 5% canary
	# of a 40%-error release hurts 5% of the release's damage.
	sim.set_error_rate(node, _err_old * (1.0 - w) + w * _release.error_rate)
