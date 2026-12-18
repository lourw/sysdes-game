class_name BusinessModel
extends RefCounted
## Business models for docs/02: only endpoints tagged with the model's
## business action earn, and these models earn continuously. The simulator
## wires earn() into the docs/03 §8 settle in T4. Pure RefCounted, no
## randomness.


var _client: Dictionary = {}
var _endpoints: Array = []


func configure(client: Dictionary, level: Dictionary) -> void:
	_client = client
	_endpoints = level.get("endpoints", [])


## Revenue this tick. `_actions_by_endpoint` maps endpoint name to the
## number of successful requests. The base model (no model, or an
## unknown one) earns nothing.
func earn(_tick: int, _actions_by_endpoint: Dictionary) -> float:
	return 0.0


static func create(model: String, client: Dictionary, level: Dictionary) -> BusinessModel:
	var m: BusinessModel
	match model:
		"ads":
			m = AdsModel.new()
		"e_commerce":
			m = EcommerceModel.new()
		"marketplace":
			m = MarketplaceModel.new()
		"subscription":
			m = SubscriptionModel.new()
		_:
			m = BusinessModel.new()
	m.configure(client, level)
	return m


## Continuously-earning model: rate per successful request on endpoints
## tagged with `_tag`; untagged endpoints earn nothing.
class TaggedModel extends BusinessModel:
	var _tag: String = ""
	var _rate_per_action: float = 0.0

	func configure(client: Dictionary, level: Dictionary) -> void:
		super(client, level)
		_setup()

	func _setup() -> void:
		pass

	func earn(_tick: int, actions_by_endpoint: Dictionary) -> float:
		var total: float = 0.0
		for ep: Dictionary in _endpoints:
			if str(ep.get("action", "")) != _tag:
				continue
			total += float(actions_by_endpoint.get(str(ep.get("name", "")), 0.0)) \
				* _rate_per_action
		return total


## Ads (docs/02): revenue_per_view per ad view served.
class AdsModel extends TaggedModel:
	func _setup() -> void:
		_tag = "ad_view"
		_rate_per_action = float(_client.get("revenue_per_view", 0.0))


## E-commerce (docs/02): order_value per completed order.
class EcommerceModel extends TaggedModel:
	func _setup() -> void:
		_tag = "order"
		_rate_per_action = float(_client.get("order_value", 0.0))


## Marketplace (docs/02): a % fee on each completed transaction.
class MarketplaceModel extends TaggedModel:
	func _setup() -> void:
		_tag = "transaction"
		_rate_per_action = float(_client.get("transaction_value", 0.0)) \
			* float(_client.get("fee_pct", 0.0))


## Subscription (docs/02): active subscribers x monthly fee, paid only at
## billing intervals. Every successful "subscribe" request adds a
## subscriber, so errors cost future payouts. earn() mutates state: the
## simulator calls it at most once per tick (T4).
class SubscriptionModel extends BusinessModel:
	var _subscribers: float = 0.0
	var _monthly_fee: float = 0.0
	var _billing_interval: int = 0
	var _tpm: float = INF

	func configure(client: Dictionary, level: Dictionary) -> void:
		super(client, level)
		_subscribers = float(_client.get("subscribers", 0.0))
		_monthly_fee = float(_client.get("monthly_fee", 0.0))
		_billing_interval = int(_client.get("billing_interval", 0))
		_tpm = float(level.get("ticks_per_month", INF))

	func earn(tick: int, actions_by_endpoint: Dictionary) -> float:
		for ep: Dictionary in _endpoints:
			if str(ep.get("action", "")) == "subscribe":
				_subscribers += float(
					actions_by_endpoint.get(str(ep.get("name", "")), 0.0)
				)
		if _billing_interval <= 0 or (tick + 1) % _billing_interval != 0:
			return 0.0
		return _subscribers * _monthly_fee * _billing_interval / _tpm
