extends GutTest

## Standby setting (docs/02 §Failover, AC3): a `standby: true` DB Primary
## costs about one extra DB per month (its monthly cost doubles) and
## serves no traffic: same mu and rho as a plain DB.

const LEVEL := {"curve": [[0, 100.0], [300, 100.0]], "read_share": 0.9,
	"starting_cash": 1000.0, "revenue_per_request": 0.0,
	"ticks_per_month": 600.0}


func _graph(standby_mode: int) -> Design:
	# standby_mode: 0 = no key, 1 = standby true, 2 = standby false.
	var db_props := {"size": "M"}
	if standby_mode == 1:
		db_props["standby"] = true
	elif standby_mode == 2:
		db_props["standby"] = false
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("app", "app", {"size": "M"})
	d.add_node("db", "db", db_props)
	d.add_edge("client", "app")
	d.add_edge("app", "db")
	return d


func test_standby_doubles_db_cost() -> void:
	# Hand-computed burn: plain monthly = 100 (app M) + 300 (db M) = 400
	# → 400/600 cash per tick; standby = 100 + 600 = 700 → 700/600.
	var plain := Simulator.new(_graph(0), LEVEL, 12345)
	var standby := Simulator.new(_graph(1), LEVEL, 12345)
	var p0: Snapshot = plain.step()
	var s0: Snapshot = standby.step()
	assert_almost_eq(p0.cash, 1000.0 - 400.0 / 600.0, 0.0001,
		"plain db bills its own monthly cost")
	assert_almost_eq(s0.cash, 1000.0 - 700.0 / 600.0, 0.0001,
		"standby doubles the db's monthly cost")
	var p1: Snapshot = plain.step()
	var s1: Snapshot = standby.step()
	# Per-tick difference is exactly 300/600 = 0.5.
	assert_almost_eq((s0.cash - s1.cash) - (p0.cash - p1.cash), 0.5, 0.0001,
		"standby adds one db M per month to the burn")
	# AC3: the standby adds no capacity and serves no traffic.
	assert_eq(standby._sims["db"].model.mu, 1200.0,
		"standby adds no capacity: db M mu unchanged")
	assert_almost_eq(float(s1.nodes["db"]["rho"]), float(p1.nodes["db"]["rho"]),
		0.0001, "standby serves no traffic")
	# Default (no flag) costs the same as an explicit standby: false.
	var explicit_false := Simulator.new(_graph(2), LEVEL, 12345)
	explicit_false.step()
	var f1: Snapshot = explicit_false.step()
	assert_almost_eq(f1.cash, p1.cash, 0.0001,
		"no flag costs the same as standby: false")
