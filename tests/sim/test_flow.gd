extends GutTest


const K: int = 16


func _flow() -> Flow:
	# "api" sums to 200, "read" to 100, so the flow totals 300 req/s.
	var f := Flow.new()
	f.rates["api"] = PackedFloat32Array([100, 50, 25, 25, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
	f.rates["read"] = PackedFloat32Array([60, 40, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
	return f


func test_scale_conserves() -> void:
	var f := _flow()
	assert_eq(f.sum(), 300.0, "200 + 100 over all classes and buckets")
	f.scale(0.25)
	assert_eq(f.sum(), 75.0, "scaling by 0.25 scales the total by 0.25")


func test_add_conserves() -> void:
	var a := _flow()  # total 300, classes: api + read
	var b := Flow.new()
	b.rates["api"] = PackedFloat32Array([10, 10, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
	b.rates["write"] = PackedFloat32Array([30, 20, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
	# b totals 70; a's "api" grows to [110, 60, 25, 25] = 220.
	a.add(b)
	assert_eq(a.sum(), 370.0, "a.sum() must equal a-before + b-before")
	assert_true(a.rates.has("write"), "a class only in b must be inserted into a")
	var api: PackedFloat32Array = a.rates["api"]
	assert_eq(api[0], 110.0, "shared classes are added bucket by bucket")
	assert_eq(api[1], 60.0)


func test_split_conserves() -> void:
	var f := _flow()
	var parts: Array[Flow] = f.split(PackedFloat32Array([0.5, 0.3, 0.2]))
	assert_eq(parts.size(), 3, "one Flow per share")
	var total: float = 0.0
	for p: Flow in parts:
		total += p.sum()
	assert_almost_eq(total, 300.0, 1e-2, "halves + tenths must add back to 300")
	assert_eq(f.sum(), 300.0, "split must not mutate self")


func test_filter_conserves() -> void:
	var f := _flow()
	var api: float = f.filter_classes(["api"]).sum()
	var read: float = f.filter_classes(["read"]).sum()
	assert_eq(api + read, f.sum(), "disjoint class filters must partition the total")
	assert_eq(api, 200.0)
	assert_eq(read, 100.0)
	var bucket0: Flow = f.filter_bucket(0)
	assert_eq(bucket0.sum(), 160.0, "bucket 0 column is 100 + 60")
	assert_eq(f.sum(), 300.0, "filters must not mutate self")
	assert_eq(f.rates.size(), 2, "filters must not drop classes from self")
