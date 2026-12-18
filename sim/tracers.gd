class_name Tracers
extends RefCounted
## Samples the tick's tracer requests (docs/03 §6): each one walks the graph
## picking branches in proportion to the tick's flow split, accumulating
## per-node time and edge latency, tagged with an endpoint. Pure; the rng
## comes from the run seed so a run replays exactly.

const COUNT := 200
const EDGE_LATENCY := 0.001  # s, within-region edge, docs/03:243


## Returns {"totals": Array, "endpoints": Array, "visits": Dictionary}:
## totals[j] = tracer j's end-to-end seconds, endpoints[j] = its endpoint
## index (-1 untagged), visits[id] = how many tracers entered node id.
## `nodes` maps id -> NodeModel.step dict ("rate", "wait", "throughput");
## `weights` maps "from>to" -> req/s (the flow split). Draw order: tracers
## in index order, hops in downstream() order.
static func sample(
	design: Design, sims: Dictionary, nodes: Dictionary, weights: Dictionary,
	endpoints: Array, rng: RandomNumberGenerator
) -> Dictionary:
	var starts: Array[String] = _starts(sims, nodes)
	# Build the per-node tables once per tick: tracers then do no string
	# formatting, downstream() calls or nested dict lookups per hop
	# (perf guard tests/sim/test_perf.gd keeps the tick under 1 ms).
	var base: Dictionary = {}  # id -> base latency (s)
	var waits: Dictionary = {}  # id -> mean exponential wait (s)
	var dests: Dictionary = {}  # id -> Array[String], branches kept
	var cums: Dictionary = {}  # id -> cumulative weights, +absorption band
	for id in design.nodes:
		base[id] = float(sims[id].base_latency)
		waits[id] = float(nodes.get(id, {}).get("wait", 0.0))
		var downs: Array[String] = design.downstream(id)
		if downs.is_empty():
			continue
		var cum := PackedFloat64Array()
		var acc: float = 0.0
		for d in downs:
			acc += float(weights.get("%s>%s" % [id, d], 0.0))
			cum.append(acc)
		# Work the node absorbs instead of forwarding (CDN/cache hits) still
		# counts against its throughput, so the gap to throughput is the
		# absorbed share: append it as one more band the walk can draw.
		var thr: float = float(nodes.get(id, {}).get("throughput", 0.0))
		if thr > acc * (1.0 + 1e-6):
			cum.append(thr)
		if acc > 0.0 and not sims[id].decouples_callers():
			# zero-weight fan-out is a dead end; a decoupling node (Queue)
			# ends tracers at its ack, nothing downstream adds to rt
			dests[id] = downs
			cums[id] = cum
	var totals: Array = []
	var tags: Array = []
	var visits: Dictionary = {}
	for j in COUNT:
		tags.append(_pick_endpoint(endpoints, rng))
		var total: float = 0.0
		if j < starts.size():
			total = _walk(rng, starts[j], base, waits, dests, cums, visits)
		totals.append(total)
	return {"totals": totals, "endpoints": tags, "visits": visits}


## COUNT tracers split across the sources proportional to nodes[id]["rate"]
## (largest remainder, insertion order breaks ties; even split if no rate).
static func _starts(sims: Dictionary, nodes: Dictionary) -> Array[String]:
	var sources: Array[String] = []
	for id in sims:
		var sim: ComponentSim = sims[id]
		if sim.is_source():
			sources.append(str(id))
	var starts: Array[String] = []
	if sources.is_empty():
		return starts
	var rates: Array[float] = []
	var sum: float = 0.0
	for id in sources:
		var r: float = maxf(0.0, float(nodes.get(id, {}).get("rate", 0.0)))
		rates.append(r)
		sum += r
	if sum <= 0.0:
		rates.fill(1.0)  # no traffic info → split evenly
		sum = float(sources.size())
	var counts: Array[int] = []
	var given: int = 0
	for w in rates:
		var c: int = int(float(COUNT) * w / sum)
		counts.append(c)
		given += c
	# Hand the leftover seats to the largest fractional quotas; `>` keeps
	# the earliest source on a tie.
	var used: Array[bool] = []
	for i in sources.size():
		used.append(false)
	for seat in COUNT - given:
		var best: int = -1
		var best_frac: float = -1.0
		for i in sources.size():
			if used[i]:
				continue
			var frac: float = float(COUNT) * rates[i] / sum - float(counts[i])
			if frac > best_frac:
				best_frac = frac
				best = i
		if best < 0:
			break
		used[best] = true
		counts[best] += 1
	for i in sources.size():
		for k in counts[i]:
			starts.append(sources[i])
	return starts


## One tracer from `start` to a dead end: service + exponential wait per
## node, EDGE_LATENCY per hop, branch picked against the cumulative-weight
## table. Acyclic graph, so this always terminates. Draw order per hop is
## unchanged: wait draw, then branch draw. An absorbing node (CDN/cache hit
## share) appends one extra band to its table; drawing it ends the tracer
## here, and a decoupling node (Queue) has no table at all — its ack is
## the response.
static func _walk(
	rng: RandomNumberGenerator, start: String,
	base: Dictionary, waits: Dictionary, dests: Dictionary, cums: Dictionary,
	visits: Dictionary
) -> float:
	var total: float = 0.0
	var id: String = start
	while true:
		visits[id] = int(visits.get(id, 0)) + 1
		total += float(base[id])
		var m: float = float(waits[id])
		if m > 0.0:
			total += -m * log(1.0 - rng.randf())  # exponential, mean m
		if not dests.has(id):
			return total  # dead end, absorbed-only, or a decoupling node
		var cum: PackedFloat64Array = cums[id]
		var dd: Array[String] = dests[id]
		var u: float = rng.randf() * cum[cum.size() - 1]
		if u >= cum[dd.size() - 1]:
			return total  # absorbed here: no edge latency, no further hops
		var pick: String = dd[dd.size() - 1]
		for i in dd.size():
			if u < cum[i]:
				pick = dd[i]
				break
		total += EDGE_LATENCY
		id = pick
	return total


## Endpoint index chosen by cumulative share normalized by the sum;
## -1 when there are no endpoints or no share to draw on.
static func _pick_endpoint(endpoints: Array, rng: RandomNumberGenerator) -> int:
	var sum: float = 0.0
	for ep in endpoints:
		sum += float(ep.get("share", 0.0))
	if endpoints.is_empty() or sum <= 0.0:
		return -1
	var u: float = rng.randf() * sum
	var acc: float = 0.0
	for i in endpoints.size():
		acc += float(endpoints[i].get("share", 0.0))
		if u < acc:
			return i
	return endpoints.size() - 1


## Nearest-rank percentile of `sorted_vals` (ascending): the value at index
## ceil(q · n) − 1. 0.0 for an empty array.
static func percentile(sorted_vals: Array, q: float) -> float:
	if sorted_vals.is_empty():
		return 0.0
	var idx: int = int(ceilf(q * float(sorted_vals.size()))) - 1
	return float(sorted_vals[maxi(idx, 0)])


## Headline percentiles of unsorted trip times (seconds):
## {"p50", "p95", "p99"}, nearest-rank over a sorted copy.
static func percentiles(vals: Array) -> Dictionary:
	var sorted_vals: Array = vals.duplicate()
	sorted_vals.sort()
	return {
		"p50": percentile(sorted_vals, 0.5),
		"p95": percentile(sorted_vals, 0.95),
		"p99": percentile(sorted_vals, 0.99),
	}
