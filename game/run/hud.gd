class_name RunHud
extends Label
## Live-run HUD (docs/05 MVP run view): cash, p99 in ms, error rate and
## tick / length, refreshed from every Snapshot.


func show_snapshot(snap: Snapshot, length: int) -> void:
	text = "cash $%d   p99 %d ms   err %.1f%%   tick %d/%d" % [
		int(snap.cash),
		roundi(1000.0 * snap.p99),
		100.0 * snap.error_rate,
		snap.tick + 1,
		length,
	]
