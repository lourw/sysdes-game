extends GutTest


func test_weights_sum_to_one() -> void:
	for skew in [0.0, 1.0, 2.0]:
		var w: PackedFloat32Array = KeyBuckets.weights(skew)
		assert_eq(w.size(), KeyBuckets.K, "K weights at skew %s" % skew)
		var total: float = 0.0
		for i in range(KeyBuckets.K):
			total += w[i]
		assert_almost_eq(total, 1.0, 1e-5, "weights must sum to 1 at skew %s" % skew)


func test_uniform_at_zero_skew() -> void:
	var w: PackedFloat32Array = KeyBuckets.weights(0.0)
	for i in range(KeyBuckets.K):
		assert_almost_eq(w[i], 0.0625, 1e-5, "bucket %d uniform at skew 0" % i)


func test_bucket_zero_grows_with_skew() -> void:
	var w0: float = KeyBuckets.weights(0.0)[0]
	var w1: float = KeyBuckets.weights(1.0)[0]
	var w2: float = KeyBuckets.weights(2.0)[0]
	# Hand-computed: 1/16, 1/H16 (H16 = 3.380729), 1/sum(k^-2, 1..16) = 1/1.584346.
	assert_almost_eq(w0, 0.0625, 1e-5, "w[0] at skew 0")
	assert_almost_eq(w1, 0.295794, 1e-5, "w[0] at skew 1")
	assert_almost_eq(w2, 0.631175, 1e-5, "w[0] at skew 2")
	assert_lt(w0, w1, "w[0] grows from skew 0 to 1")
	assert_lt(w1, w2, "w[0] grows from skew 1 to 2")


func test_bucket_zero_hottest() -> void:
	var w: PackedFloat32Array = KeyBuckets.weights(1.0)
	assert_gt(w[0], w[1], "bucket 0 hotter than bucket 1 at skew 1")
	for i in range(1, KeyBuckets.K):
		assert_true(w[i] <= w[i - 1], "weights non-increasing at i = %d" % i)
