extends GutTest

## App class routing (docs/03 §5 "Read Replica — reads only"): reads go
## to healthy replicas (evenly), writes (×3 units) always to the primary.
## LEVEL read_share 0.9 with app S (C 300) is unsaturated at 200, so the
## app throughput is exactly 200 and the edges show the split directly:
## reads 200 × 0.9, writes 200 × 3 × 0.1 (amp 1.2 total, class-split).

const LEVEL := {"curve": [[0, 200.0], [300, 200.0]], "read_share": 0.9}


func _design(replicas: Array[String]) -> Design:
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("app", "app", {"size": "S"})
	d.add_node("db", "db", {"size": "M"})
	d.add_edge("client", "app")
	d.add_edge("app", "db")
	for r in replicas:
		d.add_node(r, "replica", {"size": "M"})
		d.add_edge("app", r)
	return d


func test_reads_prefer_replica_writes_to_db() -> void:
	var sim := Simulator.new(_design(["replica"]), LEVEL, 12345)
	var s: Snapshot = sim.step()
	assert_almost_eq(float(s.edges["app>replica"]), 180.0, 0.0001,
		"reads (0.9 x 200) go to the replica")
	assert_almost_eq(float(s.edges["app>db"]), 60.0, 0.0001,
		"writes (3 x 0.1 x 200) stay on the primary")
	assert_eq(float(s.error_rate), 0.0, "healthy replica serves reads error-free")


func test_reads_split_evenly_across_replicas() -> void:
	var sim := Simulator.new(_design(["r1", "r2"]), LEVEL, 12345)
	var s: Snapshot = sim.step()
	assert_almost_eq(float(s.edges["app>r1"]), 90.0, 0.0001,
		"half the reads to each replica")
	assert_almost_eq(float(s.edges["app>r2"]), 90.0, 0.0001,
		"half the reads to each replica")
	assert_almost_eq(float(s.edges["app>db"]), 60.0, 0.0001,
		"writes stay on the primary")
	assert_eq(float(s.error_rate), 0.0, "even split costs no errors")


func test_crashed_replica_gets_no_reads() -> void:
	var sim := Simulator.new(_design(["r1", "r2"]), LEVEL, 12345)
	sim.step()
	sim._sims["r1"].crash()
	var s: Snapshot = sim.step()
	assert_eq(float(s.edges["app>r1"]), 0.0, "crashed replica is bypassed")
	assert_almost_eq(float(s.edges["app>r2"]), 180.0, 0.0001,
		"the healthy replica takes all reads")
	assert_almost_eq(float(s.edges["app>db"]), 60.0, 0.0001,
		"writes stay on the primary")
	assert_eq(float(s.error_rate), 0.0, "one replica down costs no errors")


func test_reads_return_to_primary_when_all_replicas_down() -> void:
	var sim := Simulator.new(_design(["r1", "r2"]), LEVEL, 12345)
	sim.step()
	sim._sims["r1"].crash()
	sim._sims["r2"].crash()
	# All replicas down: reads return to the primary (full amp, honest
	# latency) and never turn into errors — same degrade-never-error
	# behavior as a down cache-aside cache (docs/03 §5).
	var s: Snapshot = sim.step()
	assert_eq(float(s.edges["app>r1"]), 0.0, "crashed replica is bypassed")
	assert_eq(float(s.edges["app>r2"]), 0.0, "crashed replica is bypassed")
	assert_almost_eq(float(s.edges["app>db"]), 240.0, 0.0001,
		"primary takes reads + writes (200 x (0.9 + 3 x 0.1))")
	assert_eq(float(s.error_rate), 0.0, "all replicas down degrades, never errors")


func test_replica_saturates_like_any_pool() -> void:
	# Same tables as the DB (docs/03 §9): an S replica is 1 server at
	# mu 500, so 600 in gives rho 1.2 and a queue that grows 100/tick.
	var r := ReplicaSim.new({"size": "S"}, {})
	var res := r.model.step(600.0)
	assert_almost_eq(float(res["rho"]), 1.2, 0.0001, "600 over capacity 500")
	assert_almost_eq(float(res["backlog"]), 100.0, 0.0001,
		"(rate - capacity) x dt accumulates")
	assert_almost_eq(float(res["wait"]), 0.2, 0.0001, "backlog / capacity")
	assert_almost_eq(float(res["throughput"]), 500.0, 0.0001,
		"saturated pool serves at capacity")
	assert_almost_eq(float(res["dropped"]), 0.0, 0.0001,
		"unbounded queue drops nothing")
	var res2 := r.model.step(600.0)
	assert_almost_eq(float(res2["backlog"]), 200.0, 0.0001,
		"queue keeps growing while overloaded")
	assert_almost_eq(float(res2["wait"]), 0.4, 0.0001, "backlog / capacity")
	# Same pool math as the primary DB at the same size.
	var db := DbSim.new({"size": "S"}, {})
	var dres := db.model.step(600.0)
	assert_almost_eq(float(dres["rho"]), float(res["rho"]), 0.0001,
		"replica rho matches the DB pool")
	assert_almost_eq(float(dres["backlog"]), float(res["backlog"]), 0.0001,
		"replica backlog matches the DB pool")
	assert_almost_eq(float(dres["wait"]), float(res["wait"]), 0.0001,
		"replica wait matches the DB pool")
	assert_almost_eq(float(dres["throughput"]), float(res["throughput"]), 0.0001,
		"replica throughput matches the DB pool")
