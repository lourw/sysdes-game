class_name Economy
extends RefCounted
## Cash ledger for docs/03 §8: every tick settles
## cash += revenue − monthly/tpm − usage/operation charges.
## Pure RefCounted; no randomness.


var cash: float
var was_in_debt: bool = false  # run has been in debt, docs/03 §7b
var monthly: float = 0.0  # Σ running costs, $/month (§9)
var _tpm: float  # ticks_per_month from the level (INF without one)


func _init(level: Dictionary) -> void:
	cash = float(level.get("starting_cash", 0.0))
	_tpm = float(level.get("ticks_per_month", INF))


func settle(revenue: float, charges: float) -> void:
	cash += revenue - monthly / _tpm - charges
	if cash < 0.0:
		was_in_debt = true  # sticky, never reset (docs/03 §7b)


## AC3 usage costs (docs/03 §8): CDN GB at $0.08/GB plus queue messages
## at $0.40 per million, read off this tick's per-component meters.
static func usage_charge(sims: Dictionary) -> float:
	var total: float = 0.0
	for sim: ComponentSim in sims.values():
		if sim is CdnSim:
			total += (sim as CdnSim).gb_served * CdnSim.PRICE_PER_GB
		elif sim is QueueSim:
			total += (sim as QueueSim).msgs_served \
				* QueueSim.PRICE_PER_M_MSGS / 1000000.0
	return total


## Latency → conversion (docs/02 "Latency hurts conversion", docs/03 §8):
## 1.0 while p95 stays at or under the client's latency_threshold_ms, then
## falls linearly — conversion_slope per ms above it — to conversion_floor.
## Absent fields (threshold INF, slope 0, floor 0) mean exactly 1.0.
static func conversion(p95_ms: float, client: Dictionary) -> float:
	var threshold_ms: float = float(client.get("latency_threshold_ms", INF))
	if p95_ms <= threshold_ms:
		return 1.0
	return maxf(float(client.get("conversion_floor", 0.0)), 1.0 \
		- float(client.get("conversion_slope", 0.0)) * (p95_ms - threshold_ms))
