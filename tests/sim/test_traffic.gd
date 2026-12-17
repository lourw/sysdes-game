extends GutTest


const CURVE: Array = [
	[0, 1000.0], [120, 1000.0], [125, 8000.0], [200, 8000.0], [260, 1500.0],
]


func _traffic() -> Traffic:
	# Doc example curve (docs/03 §2 "Traffic curves"), noise unset (defaults 0).
	return Traffic.new({"curve": CURVE}, 12345)


func test_rate_interpolates_and_holds() -> void:
	var t: Traffic = _traffic()
	assert_almost_eq(t.rate_at(0), 1000.0, 0.001)  # at first keyframe
	assert_almost_eq(t.rate_at(60), 1000.0, 0.001)  # flat between equal keyframes
	assert_almost_eq(t.rate_at(122), 3800.0, 0.001)  # 1000 + 7000 * 2/5
	assert_almost_eq(t.rate_at(230), 4750.0, 0.001)  # 8000 + (1500-8000) * 30/60
	assert_almost_eq(t.rate_at(300), 1500.0, 0.001)  # holds after last keyframe


func test_empty_curve_is_zero() -> void:
	assert_almost_eq(Traffic.new({}, 1).rate_at(5), 0.0, 0.001)


func test_noise_zero_is_exact() -> void:
	# No "noise" key → rate is the curve value exactly, no jitter.
	var t: Traffic = Traffic.new({"curve": [[0, 1000.0], [100, 2000.0]]}, 12345)
	assert_eq(t.rate_at(50), 1500.0)


func test_same_seed_same_noise() -> void:
	var level := {"curve": [[0, 1000.0], [100, 2000.0]], "noise": 0.05}
	var a: Traffic = Traffic.new(level, 12345)
	var b: Traffic = Traffic.new(level, 12345)
	for t in range(50):
		assert_eq(a.rate_at(t), b.rate_at(t), "tick %d" % t)


func test_other_seed_differs() -> void:
	var level := {"curve": [[0, 1000.0], [100, 2000.0]], "noise": 0.05}
	var a: Traffic = Traffic.new(level, 12345)
	var b: Traffic = Traffic.new(level, 12346)
	var differs := false
	for t in range(50):
		if a.rate_at(t) != b.rate_at(t):
			differs = true
	assert_true(differs, "seed 12345 and 12346 must produce different noise")


func test_noise_stays_bounded() -> void:
	# 0.05 * gaussian: |rate - 1000| stays within 6 sigma (0.3 * 1000 / 5).
	var t: Traffic = Traffic.new(
		{"curve": [[0, 1000.0], [1000, 1000.0]], "noise": 0.05}, 7)
	for i in range(200):
		var r := t.rate_at(i)
		assert_between(r, 700.0, 1300.0, "tick %d" % i)
