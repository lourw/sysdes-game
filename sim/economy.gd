class_name Economy
extends RefCounted
## Cash ledger for docs/03 §8: every tick settles
## cash += revenue − monthly/tpm − usage/operation charges.
## Pure RefCounted; no randomness.


var cash: float
var monthly: float = 0.0  # Σ running costs, $/month (§9)
var _tpm: float  # ticks_per_month from the level (INF without one)


func _init(level: Dictionary) -> void:
	cash = float(level.get("starting_cash", 0.0))
	_tpm = float(level.get("ticks_per_month", INF))


func settle(revenue: float, charges: float) -> void:
	cash += revenue - monthly / _tpm - charges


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
