extends GutTest
## Queue component (docs/03 §5 line 229, §9 line 335): 2 ms ack, 20,000
## msg/s per instance, 100k max backlog, drops past full. All numbers
## hand-computed against NodeModel.step.


func test_queue_registry_defaults() -> void:
	# docs/03 §9: Queue 20,000 msg/s / 100k backlog, ack 2 ms, $30/month.
	var c: ComponentSim = ComponentRegistry.create("queue", {}, {})
	assert_eq(c.model.mu, 20000.0, "queue mu is msg/s per instance")
	assert_eq(c.model.max_queue, 100000.0, "default max backlog")
	assert_eq(c.base_latency, 0.002, "ack latency")
	assert_eq(c.monthly_cost, 30.0, "monthly cost")
	assert_eq(c.forward_classes(), ["job"], "queue emits jobs downstream")
	assert_false(c.is_sink(), "queue forwards, it does not complete")


func test_queue_acks_buffers_and_limits_emit() -> void:
	# AC1. Capacity = 1 server * 20000. In at 25000: emit caps at 20000,
	# the 5000/s shortfall sits in the backlog as lag, nothing drops.
	var c: ComponentSim = ComponentRegistry.create("queue", {}, {})
	var r: Dictionary = c.model.step(25000.0)
	assert_eq(r["throughput"], 20000.0, "emit capped at capacity")
	assert_eq(c.model.backlog, 5000.0, "shortfall shows as lag")
	assert_eq(r["dropped"], 0.0, "no drops while backlog has room")
	# Next tick with no arrivals: the 5000 backlog drains at full capacity.
	r = c.model.step(0.0)
	assert_eq(r["throughput"], 5000.0, "drain emits the whole backlog")
	assert_eq(c.model.backlog, 0.0, "backlog empty after drain")


func test_queue_full_drops() -> void:
	# AC2. Max backlog 100. In at 150/s over the 20000 capacity (20150):
	# 100 fill the backlog, the remaining 50 are dropped. (The packet's
	# literal 250.0 assumes capacity 100; at the real mu of 20000 the
	# same hand-computed backlog/dropped pair comes from 20150.)
	var c: ComponentSim = ComponentRegistry.create("queue", {"max_backlog": 100.0}, {})
	var r: Dictionary = c.model.step(20150.0)
	assert_eq(c.model.backlog, 100.0, "backlog fills to the cap")
	assert_eq(r["dropped"], 50.0, "overflow past a filling full queue drops")
	# Queue now full, in at 1000/s over capacity (21000): capacity emits
	# 20000, the backlog stays at 100, the 1000/s overage is dropped.
	r = c.model.step(21000.0)
	assert_eq(c.model.backlog, 100.0, "backlog stays at the cap")
	assert_eq(r["dropped"], 1000.0, "overage into a full queue drops")


func test_router_accepts_jobs() -> void:
	assert_true(Router.accepts("queue", "job"), "queue accepts jobs")
	assert_false(Router.accepts("queue", "read"), "queue accepts nothing else")
