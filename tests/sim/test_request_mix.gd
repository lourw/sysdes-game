extends GutTest


## Average work per request from a level's endpoints (docs/03 §2).
## Mixes are compared with a small tolerance so `1.0 - 0.9` style
## fallbacks pass exactly.
func _assert_mix(got: Dictionary, read: float, write: float, job: float) -> void:
	assert_eq(got.size(), 3, "mix has exactly read/write/job")
	assert_almost_eq(float(got.get("read")), read, 0.0001)
	assert_almost_eq(float(got.get("write")), write, 0.0001)
	assert_almost_eq(float(got.get("job")), job, 0.0001)


func test_per_request_endpoint_mix() -> void:
	# Hand-computed at total 1.0, shares summing to 1.0:
	# 0.9 * 3 reads = 2.7 reads, 0.1 * 1 write = 0.1, 0.1 * 1 enqueue = 0.1.
	var level := {"endpoints": [
		{"name": "GET /feed", "share": 0.9, "work": [{"op": "read", "entity": "posts", "count": 3}]},
		{"name": "POST /photo", "share": 0.1, "work": [
			{"op": "write", "entity": "photos", "count": 1},
			{"op": "enqueue", "job": "thumbnail"},
		]},
	]}
	_assert_mix(RequestMix.per_request(level), 2.7, 0.1, 0.1)


func test_per_request_unnormalized_shares() -> void:
	# Shares 1.8 + 0.2 = 2.0: expand_all gives 5.4 read, 0.2 write, 0.2 job;
	# dividing by the share sum gives the same average as above.
	var level := {"endpoints": [
		{"name": "GET /feed", "share": 1.8, "work": [{"op": "read", "entity": "posts", "count": 3}]},
		{"name": "POST /photo", "share": 0.2, "work": [
			{"op": "write", "entity": "photos", "count": 1},
			{"op": "enqueue", "job": "thumbnail"},
		]},
	]}
	_assert_mix(RequestMix.per_request(level), 2.7, 0.1, 0.1)


func test_fallback_without_endpoints() -> void:
	# AC2: no endpoints -> today's numbers from read_share.
	_assert_mix(RequestMix.per_request({"read_share": 0.9}), 0.9, 0.1, 0.0)
	# read_share defaults to 1.0.
	_assert_mix(RequestMix.per_request({}), 1.0, 0.0, 0.0)


func test_fallback_endpoints_without_work() -> void:
	# Endpoints present but nothing that maps to a request class -> same fallback.
	var level := {
		"read_share": 0.9,
		"endpoints": [
			{"name": "GET /feed", "share": 0.9, "work": []},
			{"name": "POST /photo", "share": 0.1, "work": []},
		],
	}
	_assert_mix(RequestMix.per_request(level), 0.9, 0.1, 0.0)


func test_fallback_zero_share_sum() -> void:
	# Shares sum to 0 -> no division possible -> fallback.
	var level := {
		"read_share": 0.9,
		"endpoints": [
			{"name": "GET /feed", "share": 0.0, "work": [{"op": "read", "entity": "posts", "count": 3}]},
		],
	}
	_assert_mix(RequestMix.per_request(level), 0.9, 0.1, 0.0)


func test_needing_endpoint_share() -> void:
	# Hand-computed: the mutate endpoint (share 0.1) is the only one
	# using write or job, so needing(["job"]) = 0.1 / 1.0; both classes
	# together still count those requests once.
	var level := {"endpoints": [
		{"name": "GET /feed", "share": 0.9, "work": [{"op": "read", "entity": "posts", "count": 3}]},
		{"name": "POST /photo", "share": 0.1, "work": [
			{"op": "write", "entity": "photos", "count": 1},
			{"op": "enqueue", "job": "thumbnail"},
		]},
	]}
	assert_almost_eq(RequestMix.needing(level, ["read"]), 0.9, 0.0001)
	assert_almost_eq(RequestMix.needing(level, ["write"]), 0.1, 0.0001)
	assert_almost_eq(RequestMix.needing(level, ["job"]), 0.1, 0.0001)
	assert_almost_eq(RequestMix.needing(level, ["write", "job"]), 0.1, 0.0001)
	assert_almost_eq(
		RequestMix.needing(level, ["read", "write", "job"]), 1.0, 0.0001)
	# Unnormalized shares 1.8 + 0.2: the same fractions over the sum 2.0.
	var unnormalized := {"endpoints": [
		{"name": "GET /feed", "share": 1.8, "work": [{"op": "read", "entity": "posts", "count": 3}]},
		{"name": "POST /photo", "share": 0.2, "work": [{"op": "enqueue", "job": "thumbnail"}]},
	]}
	assert_almost_eq(RequestMix.needing(unnormalized, ["job"]), 0.1, 0.0001)


func test_needing_fallback_without_endpoints() -> void:
	# Legacy split: read → read_share, write → 1 - read_share, job → 0.
	assert_almost_eq(RequestMix.needing({"read_share": 0.9}, ["read"]), 0.9, 0.0001)
	assert_almost_eq(RequestMix.needing({"read_share": 0.9}, ["write"]), 0.1, 0.0001)
	assert_almost_eq(RequestMix.needing({"read_share": 0.9}, ["job"]), 0.0, 0.0001)
	assert_almost_eq(
		RequestMix.needing({"read_share": 0.9}, ["read", "write"]), 1.0, 0.0001)
	# Zero share sum -> fallback too.
	var zero_level := {
		"read_share": 0.9,
		"endpoints": [
			{"name": "GET /feed", "share": 0.0, "work": [{"op": "read"}]},
		],
	}
	assert_almost_eq(RequestMix.needing(zero_level, ["write"]), 0.1, 0.0001)


func test_static_share() -> void:
	# Hand-computed: the static endpoint's share over the share sum.
	var level := {"endpoints": [
		{"name": "GET /asset", "share": 0.25,
			"work": [{"op": "static", "entity": "assets", "count": 1}]},
		{"name": "GET /feed", "share": 0.75,
			"work": [{"op": "read", "entity": "posts", "count": 3}]},
	]}
	assert_almost_eq(RequestMix.static_share(level), 0.25, 0.0001)
	# No static endpoint -> 0.0, and so is a level without endpoints.
	var api_only := {"endpoints": [
		{"name": "GET /feed", "share": 0.75,
			"work": [{"op": "read", "entity": "posts", "count": 3}]},
	]}
	assert_almost_eq(RequestMix.static_share(api_only), 0.0, 0.0001)
	assert_almost_eq(RequestMix.static_share({}), 0.0, 0.0001)
	# Unnormalized shares: 1.0 static of the sum 4.0 is still 0.25; mixed
	# work and empty work are not static endpoints.
	var mixed := {"endpoints": [
		{"name": "GET /page", "share": 1.0, "work": [
			{"op": "static", "entity": "assets", "count": 2},
			{"op": "read", "entity": "page", "count": 1},
		]},
		{"name": "GET /asset", "share": 1.0,
			"work": [{"op": "static", "entity": "assets", "count": 1}]},
		{"name": "GET /feed", "share": 2.0,
			"work": [{"op": "read", "entity": "posts", "count": 3}]},
		{"name": "GET /none", "share": 0.0, "work": []},
	]}
	assert_almost_eq(RequestMix.static_share(mixed), 0.25, 0.0001)


func test_static_share_zero_share_sum() -> void:
	# Shares sum to 0 -> no division possible -> 0.0.
	var level := {"endpoints": [
		{"name": "GET /asset", "share": 0.0,
			"work": [{"op": "static", "entity": "assets"}]},
	]}
	assert_almost_eq(RequestMix.static_share(level), 0.0, 0.0001)


func _static_level() -> Dictionary:
	return {
		"curve": [[0, 100.0], [300, 100.0]],
		"endpoints": [
			{"name": "GET /asset", "share": 0.25,
				"work": [{"op": "static", "entity": "assets", "count": 1}]},
			{"name": "GET /feed", "share": 0.75,
				"work": [{"op": "read", "entity": "posts", "count": 3}]},
		],
	}


func test_static_fraction_passes_through_an_lb() -> void:
	# client -> lb -> app S -> DB M at 100 req/s: the client's 0.25 static
	# share rides every edge, so after one step the App sees 25 static of
	# the 100 req/s it receives.
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("lb", "lb")
	d.add_node("app", "app", {"size": "S"})
	d.add_node("db", "db", {"size": "M"})
	d.add_edge("client", "lb")
	d.add_edge("lb", "app")
	d.add_edge("app", "db")
	var sim := Simulator.new(d, _static_level(), 12345)
	sim.step()
	assert_almost_eq(
		(sim._sims["client"] as ClientSim).static_fraction, 0.25, 0.0001,
		"the source carries the level's static share")
	assert_almost_eq(
		(sim._sims["lb"] as ComponentSim).static_fraction, 0.25, 0.0001,
		"the lb forwards the share unchanged")
	assert_almost_eq(
		(sim._sims["app"] as ComponentSim).static_fraction, 0.25, 0.0001,
		"the app receives the same 0.25 static share")


func test_cdn_beside_app_gets_exactly_the_static_requests() -> void:
	# AC1 regression (item 106): a CDN wired beside an App (client -> cdn
	# -> app -> db) receives exactly the level's static requests — 0.25 of
	# the 100 req/s on its input edge — and none when the level has no
	# static endpoint.
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("cdn", "cdn")
	d.add_node("app", "app", {"size": "M"})
	d.add_node("db", "db", {"size": "M"})
	d.add_edge("client", "cdn")
	d.add_edge("cdn", "app")
	d.add_edge("app", "db")
	var sim := Simulator.new(d, _static_level(), 12345)
	var s: Snapshot = sim.step()
	var static_received: float = \
		(sim._sims["cdn"] as ComponentSim).static_fraction \
		* float(s.edges["client>cdn"])
	assert_almost_eq(static_received, 25.0, 0.0001,
		"the CDN carries exactly the level's 25 req/s of static")
	# No static endpoint -> the CDN carries no static at all.
	var api_level: Dictionary = _static_level()
	api_level["endpoints"] = [
		{"name": "GET /feed", "share": 1.0,
			"work": [{"op": "read", "entity": "posts", "count": 3}]},
	]
	var sim2 := Simulator.new(d, api_level, 12345)
	sim2.step()
	assert_almost_eq(
		(sim2._sims["cdn"] as ComponentSim).static_fraction, 0.0, 0.0001,
		"no static endpoint -> no static at the CDN")
