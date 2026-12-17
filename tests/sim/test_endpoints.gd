extends GutTest


func test_expand_reads_fan_out() -> void:
	# AC3: 1,000 req/s with 3 reads per request is 3,000 reads/s.
	var got := Endpoints.expand([{"op": "read", "entity": "posts", "count": 3}], 1000.0)
	assert_eq(got, {"read": 3000.0})


func test_expand_all_docs_example() -> void:
	# docs/03 §2 endpoint example at 1,000 req/s total:
	# feed  0.70 * 1000 = 700 req/s * 3 reads  = 2100 reads/s
	# photo 0.05 * 1000 =  50 req/s * (1 write + 1 enqueue) = 50 write/s, 50 job/s
	# page  0.25 * 1000 = 250 req/s * 1 static = 250 static/s
	var endpoints := [
		{"name": "GET /feed", "share": 0.70, "work": [{"op": "read", "entity": "posts", "count": 3}]},
		{"name": "POST /photo", "share": 0.05, "work": [
			{"op": "write", "entity": "photos", "count": 1},
			{"op": "enqueue", "job": "thumbnail"},
		]},
		{"name": "page load", "share": 0.25, "work": [{"op": "static", "assets": 12, "kb": 80}]},
	]
	var got := Endpoints.expand_all(endpoints, 1000.0)
	assert_eq(got, {"read": 2100.0, "write": 50.0, "job": 50.0, "static": 250.0})
	var total: float = 0.0
	for rate: float in got.values():
		total += rate
	assert_eq(total, 2450.0)


func test_expand_default_count_is_one() -> void:
	var got := Endpoints.expand([{"op": "write"}], 40.0)
	assert_eq(got, {"write": 40.0})


func test_expand_unknown_op_skipped() -> void:
	var got := Endpoints.expand([{"op": "call", "service": "auth"}], 100.0)
	assert_eq(got, {})
