extends GutTest

## LB health checks (docs/03 §Load Balancer row): an LB keeps sending to a
## crashed downstream for a 5 s detection delay (those requests error), then
## routes around it until it is healthy again. Client -> LB -> app0/app1 -> DB,
## app1 crashes from tick 0 for 30 s. LB splits 100 evenly, so app1 gets 50.

const LEVEL := {
	"curve": [[0, 100.0], [300, 100.0]],
	"read_share": 1.0,
	"events": [{"kind": "crash", "node": "app1", "at": 0, "duration": 30}],
}


func _design() -> Design:
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("lb", "lb")
	d.add_node("app0", "app", {"size": "S"})
	d.add_node("app1", "app", {"size": "S"})
	d.add_node("db", "db", {"size": "M"})
	d.add_edge("client", "lb")
	d.add_edge("lb", "app0")
	d.add_edge("lb", "app1")
	d.add_edge("app0", "db")
	d.add_edge("app1", "db")
	return d


func test_health_check_detection_delay() -> void:
	var sim := Simulator.new(_design(), LEVEL, 12345)
	# Ticks 0-4: LB still sends to the dead app1; its 50 of 100 errors out.
	for i in range(5):
		var s: Snapshot = sim.step()
		assert_almost_eq(float(s.edges["lb>app1"]), 50.0, 0.0001,
			"tick %d: still sending to app1" % i)
		assert_almost_eq(s.error_rate, 0.5, 0.0001,
			"tick %d: app1's 50 of 100 emitted error" % i)
	# Tick 5: detection delay elapsed -> app1 removed, all traffic to app0.
	var s: Snapshot = sim.step()
	assert_almost_eq(float(s.edges["lb>app1"]), 0.0, 0.0001)
	assert_almost_eq(float(s.edges["lb>app0"]), 100.0, 0.0001)
	assert_almost_eq(s.error_rate, 0.0, 0.0001)  # app0 S: 300 handles 100
	# Tick 29: crash window [0, 30) still active; app1 stays out.
	while s.tick < 29:
		s = sim.step()
	assert_almost_eq(float(s.edges["lb>app1"]), 0.0, 0.0001)
	# Tick 30: capacity_scale back to 1.0 -> rejoins rotation immediately.
	s = sim.step()
	assert_almost_eq(float(s.edges["lb>app1"]), 50.0, 0.0001)
	assert_almost_eq(float(s.edges["lb>app0"]), 50.0, 0.0001)
