extends GutTest
## Worker Pool component (docs/03 §5 line 230, §9 line 336): 400 writes/s
## per instance, $40/month, no base latency. A job costing N write units
## runs at 400/N jobs/s. All numbers hand-computed against NodeModel.step.


func test_worker_registry_defaults() -> void:
	# docs/03 §9: Worker 400 writes/s, no latency, $40/month.
	var c: ComponentSim = ComponentRegistry.create("worker", {}, {})
	assert_eq(c.model.mu, 400.0, "worker mu is writes/s per instance")
	assert_eq(c.model.servers, 1, "default single worker")
	assert_eq(c.monthly_cost, 40.0, "monthly cost")
	assert_eq(c.base_latency, 0.0, "no base latency for workers")
	assert_eq(c.forward_classes(), ["write"], "the job's work goes to the DB")


func test_worker_runs_job_work() -> void:
	# AC3. A job costing 4 write units runs at 400/4 = 100 jobs/s per
	# worker; 2 workers give capacity 2*100 = 200 jobs/s. In at 200:
	# rho = 200/200 = 1.0 (the packet's 0.25 mis-divides; the model's
	# rho is rate / (servers * mu)), throughput = min(in, capacity).
	var c: ComponentSim = ComponentRegistry.create(
		"worker", {"count": 2, "work": 4}, {})
	assert_eq(c.model.mu, 100.0, "work scales service rate: 400/4 jobs/s")
	var r: Dictionary = c.model.step(200.0)
	assert_eq(r["rho"], 1.0, "rho = 200 / (2 * 100)")
	assert_eq(r["throughput"], 200.0, "at capacity, everything runs")


func test_worker_saturates() -> void:
	# Default worker: capacity 1 * 400. In at 500: rho 1.25, emits at
	# most capacity; the 100/s shortfall becomes backlog.
	var c: ComponentSim = ComponentRegistry.create("worker", {}, {})
	var r: Dictionary = c.model.step(500.0)
	assert_eq(r["rho"], 1.25, "rho = 500 / 400")
	assert_eq(r["throughput"], 400.0, "runs at most capacity")
	assert_eq(c.model.backlog, 100.0, "shortfall waits as backlog")


func test_worker_writes_cost_three_units() -> void:
	# AC3. A job's `work` is DB writes, and every write costs the DB 3
	# capacity units (docs/03 §9 DB row). Chain client -> queue -> worker
	# -> DB L at 100 req/s: the queue passes all 100 jobs/s to the
	# worker, so worker>db carries 100 * work * 3 = 300 units/s with
	# work 1 (100 x 1 x 3) and 600 with work 2 (100 x 2 x 3). DB L is
	# 3000 units/s, so neither load saturates it.
	var level := {"curve": [[0, 100.0], [300, 100.0]]}
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("q", "queue")
	d.add_node("w", "worker", {"work": 1})
	d.add_node("db", "db", {"size": "L"})
	d.add_edge("client", "q")
	d.add_edge("q", "w")
	d.add_edge("w", "db")
	var s: Snapshot = Simulator.new(d, level, 12345).step()
	assert_almost_eq(float(s.edges["w>db"]), 300.0, 0.0001,
		"100 jobs/s x 1 write x 3 units = 300 DB units/s")
	d = Design.new()
	d.add_node("client", "client")
	d.add_node("q", "queue")
	d.add_node("w", "worker", {"work": 2})
	d.add_node("db", "db", {"size": "L"})
	d.add_edge("client", "q")
	d.add_edge("q", "w")
	d.add_edge("w", "db")
	s = Simulator.new(d, level, 12345).step()
	assert_almost_eq(float(s.edges["w>db"]), 600.0, 0.0001,
		"100 jobs/s x 2 writes x 3 units = 600 DB units/s")


func test_router_wires_job_chain() -> void:
	# docs/03 §5 line 230: the Worker Pool's Accepts column is `job`;
	# `write` is what it forwards, not what it takes.
	assert_true(Router.accepts("worker", "job"), "worker consumes jobs")
	assert_false(Router.accepts("worker", "write"), "worker takes no writes")
	assert_false(Router.accepts("worker", "read"), "worker takes nothing else")
	# docs/03 §5: the pool consumes from the queue, so the queue tier is
	# ranked before the worker tier.
	assert_eq(
		Router.PRIORITY["job"], ["queue", "worker"], "queue tier, then workers")
	# Both accept `job`, so with a queue present the worker drops out of the
	# targets by rank, not by the accepts filter; alone, the worker tier is
	# reachable, so a queue feeding it has routable jobs (no unroutable ["job"]).
	var t: Array[String] = Router.targets("job", {"q": "queue", "w": "worker"})
	assert_eq(t, ["q"], "queue ranks before workers")
	assert_eq(
		Router.targets("job", {"w": "worker"}), ["w"], "worker tier is reachable")
