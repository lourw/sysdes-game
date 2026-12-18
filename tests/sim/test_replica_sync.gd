extends GutTest

## Replica sync phase (docs/03 §7b "New read replica", docs/02:118): a
## provisioned replica server copies from the primary for 120 s, adding
## 20% of the primary's capacity as read load while it runs, and only
## joins the replica's pool (accepting reads) when sync completes.
## Graph + LEVEL copied from test_replica.gd: app S unsaturated at 200,
## reads 0.9 × 200 to the replica, writes 3 × 0.1 × 200 to the primary.

const LEVEL := {"curve": [[0, 200.0], [300, 200.0]], "read_share": 0.9}


func _design() -> Design:
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("app", "app", {"size": "S"})
	d.add_node("db", "db", {"size": "M"})
	d.add_edge("client", "app")
	d.add_edge("app", "db")
	d.add_node("replica", "replica", {"size": "M"})
	d.add_edge("app", "replica")
	return d


func test_replica_server_syncs_for_120_ticks() -> void:
	# AC2: new replica server is "syncing" for exactly 120 ticks, joins
	# the pool only then, and adds read capacity only after it is done.
	var sim := Simulator.new(_design(), LEVEL, 12345)
	sim.queue_action({"kind": "add_app", "node": "replica"})
	var s: Snapshot = sim.step()  # tick 0: op starts, syncing
	assert_eq(s.nodes["replica"]["booting"], [120])
	assert_eq(sim.operations.size(), 1)
	var op: Operation = sim.operations[0]
	assert_eq(op.kind, "provision")
	assert_eq(op.phase, "syncing")
	for i in range(1, 120):  # ticks 1..119: still syncing, pool still 1
		s = sim.step()
		assert_eq(sim.operations.size(), 1, "tick %d" % i)
		assert_eq(sim._sims["replica"].model.servers, 1, "tick %d" % i)
		assert_almost_eq(float(s.nodes["replica"]["rho"]), 180.0 / 1200.0,
			0.0001, "tick %d: no extra read capacity while syncing" % i)
	s = sim.step()  # tick 120: sync completes, server joins the pool
	assert_eq(sim.operations.size(), 0)
	assert_eq(sim._sims["replica"].model.servers, 2)
	s = sim.step()  # tick 121: replica accepts reads on 2 servers now
	assert_almost_eq(float(s.nodes["replica"]["rho"]), 180.0 / 2400.0, 0.0001)


func test_sync_loads_primary() -> void:
	# AC2: while syncing, the primary carries its writes plus 20% of its
	# own capacity (docs/03:297 "+20%"); the load vanishes when done.
	var sim := Simulator.new(_design(), LEVEL, 12345)
	var s: Snapshot = sim.step()  # tick 0: nothing queued yet
	assert_almost_eq(float(s.nodes["db"]["rho"]), 60.0 / 1200.0, 0.0001,
		"baseline: writes only (3 × 0.1 × 200)")
	sim.queue_action({"kind": "add_app", "node": "replica"})
	for i in range(1, 120):  # ticks 1..119: sync in progress
		s = sim.step()
		if i == 5 or i == 115:
			assert_almost_eq(float(s.nodes["db"]["rho"]), 300.0 / 1200.0,
				0.0001, "tick %d: writes + 0.2 × 1200 sync load" % i)
	s = sim.step()  # tick 120: sync done
	s = sim.step()  # tick 121: primary back to writes only
	assert_almost_eq(float(s.nodes["db"]["rho"]), 60.0 / 1200.0, 0.0001,
		"sync load gone once the replica joined")
