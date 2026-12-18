extends GutTest

## A performance release (docs/02 "Why players deploy"): "v2.1 cuts CPU per
## request by 30%". Per-request CPU time scales by (1 - reduction), so the
## per-server service rate mu scales by 1/(1 - reduction) (docs/03:185).


func test_mu_multiplier() -> void:
	var r := Release.new("v2.1", 0.3)
	assert_almost_eq(r.mu_multiplier(), 1.0 / 0.7, 0.0001)


func test_apply_to_model() -> void:
	var m := NodeModel.new(2, 7.0)
	Release.new("v2.1", 0.3).apply_to(m)
	# 7.0 * (1/0.7) is exactly 10.0.
	assert_eq(m.mu, 10.0)
	# Capacity = 2 servers * 10 req/s = 20; rate 10 -> rho 0.5.
	assert_almost_eq(m.step(10.0)["rho"], 0.5, 0.0001)


func test_from_dict() -> void:
	var empty := Release.from_dict({})
	assert_eq(empty.release_name, "")
	assert_eq(empty.cpu_reduction, 0.0)
	var m := NodeModel.new(2, 7.0)
	empty.apply_to(m)
	assert_eq(m.mu, 7.0)
	var r := Release.from_dict({"name": "v2.1", "cpu_reduction": 0.3})
	assert_eq(r.release_name, "v2.1")
	assert_eq(r.cpu_reduction, 0.3)
