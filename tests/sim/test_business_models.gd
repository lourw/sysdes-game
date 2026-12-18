extends GutTest

## Business models (docs/02 table): only endpoints tagged with the model's
## business action earn; the tagged models earn continuously while the
## subscription model pays only at billing intervals. The simulator
## wiring (T4) calls earn() later; here it is driven directly with
## hand-computed numbers.


func _model(
	model: String, client: Dictionary, endpoints: Array, level: Dictionary = {}
) -> BusinessModel:
	var lvl: Dictionary = level.duplicate()
	lvl["endpoints"] = endpoints
	return BusinessModel.create(model, client, lvl)


func test_ads_earns_only_tagged_endpoints() -> void:
	var endpoints := [
		{"name": "GET /feed", "share": 1.0, "action": "ad_view"},
		{"name": "POST /photo", "share": 1.0},
	]
	var m: BusinessModel = _model("ads", {"revenue_per_view": 0.004}, endpoints)
	# Hand-computed: only GET /feed is tagged ad_view -> 500 * $0.004 = $2.00;
	# the untagged POST /photo's 100 requests earn nothing.
	assert_almost_eq(
		m.earn(0, {"GET /feed": 500.0, "POST /photo": 100.0}),
		2.0, 1e-9, "500 ad views * $0.004, untagged endpoint free"
	)


func test_ecommerce_earns_per_completed_order() -> void:
	var endpoints := [{"name": "POST /order", "share": 1.0, "action": "order"}]
	var m: BusinessModel = _model("e_commerce", {"order_value": 25.0}, endpoints)
	# Hand-computed: 3 completed orders * $25 order value = $75.
	assert_almost_eq(
		m.earn(0, {"POST /order": 3.0}), 75.0, 1e-9,
		"3 orders * $25 order value"
	)


func test_marketplace_earns_fee_per_transaction() -> void:
	var endpoints := [
		{"name": "POST /swap", "share": 1.0, "action": "transaction"},
	]
	var m: BusinessModel = _model(
		"marketplace",
		{"transaction_value": 40.0, "fee_pct": 0.02},
		endpoints
	)
	# Hand-computed: 10 transactions * ($40 * 2% fee) = $8.00.
	assert_almost_eq(
		m.earn(0, {"POST /swap": 10.0}), 8.0, 1e-9,
		"10 transactions * $0.80 fee"
	)


func test_unknown_model_and_missing_params_earn_nothing() -> void:
	var endpoints := [{"name": "POST /order", "share": 1.0, "action": "order"}]
	# Unknown and empty names fall back to the base model, and a
	# "subscription" with no billing_interval never pays: all earn nothing
	# even when tagged endpoints succeed.
	for model_name: String in ["", "subscription", "api_platform"]:
		assert_almost_eq(
			_model(model_name, {"order_value": 25.0}, endpoints)
				.earn(0, {"POST /order": 3.0}),
			0.0, 1e-9, "'%s' earns nothing yet" % model_name
		)
	# Missing client params default to 0.0, no crash.
	assert_almost_eq(
		_model("e_commerce", {}, endpoints).earn(0, {"POST /order": 3.0}),
		0.0, 1e-9, "missing order_value defaults to $0"
	)


func test_subscription_pays_only_at_intervals() -> void:
	var endpoints := [{"name": "GET /feed", "share": 1.0}]
	var client := {"subscribers": 100.0, "monthly_fee": 6.0, "billing_interval": 10}
	var m: BusinessModel = _model(
		"subscription", client, endpoints, {"ticks_per_month": 600}
	)
	# Hand-computed: 100 subs * $6 * 10 ticks / 600 ticks-per-month = $10.00
	# per interval, paid only when (tick + 1) hits the interval: ticks 0-8
	# earn 0.0, tick 9 earns 10.0, ticks 10-18 earn 0.0, tick 19 earns 10.0.
	for tick: int in range(0, 20):
		var expected: float = 10.0 if (tick + 1) % 10 == 0 else 0.0
		assert_almost_eq(m.earn(tick, {}), expected, 1e-9, "tick %d" % tick)


func test_signups_grow_the_payout() -> void:
	var endpoints := [{"name": "POST /sub", "share": 1.0, "action": "subscribe"}]
	var client := {"subscribers": 100.0, "monthly_fee": 6.0, "billing_interval": 10}
	var m: BusinessModel = _model(
		"subscription", client, endpoints, {"ticks_per_month": 600}
	)
	# Hand-computed: 5 successful signups on each of ticks 0-9 grow the
	# count to 150, so the tick-9 payout is 150 * $6 * 10 / 600 = $15.00.
	var paid: float = -1.0
	for tick: int in range(0, 10):
		paid = m.earn(tick, {"POST /sub": 5.0})
	assert_almost_eq(
		paid, 15.0, 1e-9, "tick 9 payout counts this tick's signups"
	)


func test_failed_signups_add_nothing() -> void:
	var endpoints := [{"name": "POST /sub", "share": 1.0, "action": "subscribe"}]
	var client := {"subscribers": 100.0, "monthly_fee": 6.0, "billing_interval": 10}
	var m: BusinessModel = _model(
		"subscription", client, endpoints, {"ticks_per_month": 600}
	)
	# Hand-computed: 0 successes every tick -> still 100 subs, so tick 9
	# pays 100 * $6 * 10 / 600 = $10.00: failed signups cost future revenue.
	for tick: int in range(0, 9):
		assert_almost_eq(m.earn(tick, {"POST /sub": 0.0}), 0.0, 1e-9, "pre-pay tick %d" % tick)
	assert_almost_eq(
		m.earn(9, {"POST /sub": 0.0}), 10.0, 1e-9,
		"failed signups leave the payout at 100 subs"
	)


func test_subscription_without_interval_never_pays() -> void:
	var endpoints := [{"name": "POST /sub", "share": 1.0, "action": "subscribe"}]
	# No billing_interval (and no ticks_per_month): must not pay or crash.
	var m: BusinessModel = _model(
		"subscription", {"subscribers": 100.0, "monthly_fee": 6.0}, endpoints
	)
	for tick: int in range(0, 21):
		assert_almost_eq(
			m.earn(tick, {"POST /sub": 5.0}), 0.0, 1e-9,
			"no interval means no payout on tick %d" % tick
		)
