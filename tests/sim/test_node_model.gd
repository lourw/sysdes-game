extends GutTest


func test_single_server_half_load() -> void:
	var node := NodeModel.new(1, 100.0)
	var r := node.step(50.0)
	# C = 100, rho = 0.5, service = 0.01, exp = sqrt(4)-1 = 1
	# wait = 0.01 * 0.5^1 / (1 * 0.5) = 0.01
	assert_almost_eq(float(r["wait"]), 0.0100, 0.0001)
	assert_almost_eq(float(r["latency"]), 0.0200, 0.0001)
	assert_almost_eq(float(r["rho"]), 0.5, 0.0001)
	assert_almost_eq(float(r["throughput"]), 50.0, 0.0001)
	assert_almost_eq(float(r["dropped"]), 0.0, 0.0001)
	assert_almost_eq(float(r["backlog"]), 0.0, 0.0001)


func test_two_servers_at_80_percent() -> void:
	var node := NodeModel.new(2, 100.0)
	var r := node.step(160.0)
	# C = 200, rho = 0.8, service = 0.01, exp = sqrt(6)-1 ≈ 1.44949
	# 0.8^1.44949 ≈ 0.723668 → wait = 0.01 * 0.723668 / (2 * 0.2) ≈ 0.018092
	assert_almost_eq(float(r["wait"]), 0.0181, 0.000181)  # within 1%
	assert_almost_eq(float(r["rho"]), 0.8, 0.0001)
	assert_almost_eq(float(r["latency"]), 0.01 + 0.0181, 0.000181)
	assert_almost_eq(float(r["throughput"]), 160.0, 0.0001)


func test_overload_grows_backlog() -> void:
	var node := NodeModel.new(1, 100.0)
	# C = 100, rate = 150, dt = 1 → backlog += (150-100)*1 = 50
	var r := node.step(150.0)
	assert_almost_eq(float(r["backlog"]), 50.0, 0.0001)
	assert_almost_eq(float(r["throughput"]), 100.0, 0.0001)
	# wait = backlog / C = 50 / 100
	assert_almost_eq(float(r["wait"]), 0.5, 0.0001)
	# Second tick: backlog grows another 50 requests.
	r = node.step(150.0)
	assert_almost_eq(float(r["backlog"]), 100.0, 0.0001)
	assert_almost_eq(float(r["throughput"]), 100.0, 0.0001)
	assert_almost_eq(float(r["wait"]), 1.0, 0.0001)


func test_backlog_drains() -> void:
	var node := NodeModel.new(1, 100.0)
	node.step(150.0)
	node.step(150.0)  # backlog = 100
	# rate = 50 < C = 100: drains 50 → backlog 50, throughput = 50 + 50/1
	var r := node.step(50.0)
	assert_almost_eq(float(r["backlog"]), 50.0, 0.0001)
	assert_almost_eq(float(r["throughput"]), 100.0, 0.0001)
	assert_almost_eq(float(r["dropped"]), 0.0, 0.0001)


func test_full_queue_drops() -> void:
	var node := NodeModel.new(1, 100.0, 20.0)
	# Excess is 50 but the queue only holds 20 → 30 requests dropped.
	var r := node.step(150.0)
	assert_almost_eq(float(r["backlog"]), 20.0, 0.0001)
	assert_almost_eq(float(r["dropped"]), 30.0, 0.0001)
	assert_almost_eq(float(r["throughput"]), 100.0, 0.0001)


func test_zero_capacity_has_no_nan() -> void:
	var models: Array[NodeModel] = [NodeModel.new(0, 100.0), NodeModel.new(2, 0.0)]
	for node: NodeModel in models:
		var r: Dictionary = node.step(50.0)
		for key: String in ["rate", "rho", "backlog", "wait", "latency", "dropped", "throughput"]:
			var v: float = float(r[key])
			assert_false(is_nan(v), "%s is NaN" % key)
			assert_false(is_inf(v), "%s is Inf" % key)
		assert_almost_eq(float(r["throughput"]), 0.0, 0.0001)
		assert_almost_eq(float(r["dropped"]), 50.0, 0.0001)
