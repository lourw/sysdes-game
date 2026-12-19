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
