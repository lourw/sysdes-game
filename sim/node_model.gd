class_name NodeModel
extends RefCounted

## A pool of `servers` identical servers, each with service rate `mu` (req/s).
## Tracks a backlog of queued requests across ticks: overload grows it, a full
## queue (past `max_queue`) drops requests, and it drains once rate < capacity.


var servers: int
var mu: float
var max_queue: float
var backlog: float = 0.0
var capacity_scale: float = 1.0  # events: 0 crash, 0.3 degrade (docs/03 §7)
var error_rate: float = 0.0  # scripted bad releases: X% of served fail (docs/03:301)


func _init(p_servers: int, p_mu: float, p_max_queue: float = INF) -> void:
	servers = p_servers
	mu = p_mu
	max_queue = p_max_queue


func step(rate: float, dt: float = 1.0, capacity_cap: float = INF) -> Dictionary:
	var capacity: float = float(servers) * mu * capacity_scale
	if capacity <= 0.0:
		return {
			"rate": rate,
			"rho": 0.0,
			"backlog": 0.0,
			"wait": 0.0,
			"latency": 0.0,
			"dropped": rate,
			"throughput": 0.0,
			"errored": 0.0,
		}
	# rho stays the raw CPU utilization (docs/03 §3: the lesson is that the
	# CPU is idle while the concurrency cap binds); queue and throughput
	# below derive from the effective capacity.
	var rho: float = rate / capacity
	capacity = minf(capacity, capacity_cap)  # backpressure cap, docs/03 §3
	# Move requests through the queue: excess over capacity accumulates,
	# shortfall drains what is waiting. Overflow past max_queue is dropped.
	var raw: float = backlog + (rate - capacity) * dt
	var overflow: float = maxf(raw - max_queue, 0.0)
	var drained: float = clampf(backlog - raw, 0.0, backlog)
	backlog = clampf(raw, 0.0, max_queue)
	var dropped: float = 0.0
	var drained_rate: float = 0.0
	if dt > 0.0:
		dropped = overflow / dt
		drained_rate = drained / dt
	var service: float = 1.0 / mu
	var wait: float
	if backlog > 0.0 or rho >= 1.0:
		# Overloaded: wait is the time to drain the queue at full capacity.
		wait = backlog / capacity
	else:
		# Sakasegawa approximation of M/M/c; rho clamped inside the formula only.
		var rho_c: float = minf(rho, 0.99)
		wait = service * pow(rho_c, sqrt(2.0 * float(servers + 1)) - 1.0) \
			/ (float(servers) * (1.0 - rho_c))
	# Bad releases (docs/03:301): errored requests still consumed capacity
	# (like timeouts, docs/03:210), they just never go downstream.
	var served: float = minf(rate + drained_rate, capacity)
	var errored: float = served * error_rate
	served -= errored
	return {
		"rate": rate,
		"rho": rho,
		"backlog": backlog,
		"wait": wait,
		"latency": service + wait,
		"dropped": dropped,
		"throughput": served,
		"errored": errored,
	}
