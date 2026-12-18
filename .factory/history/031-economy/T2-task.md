## Goal
Create `sim/business_models.gd` with a `BusinessModel` base and the three continuously-earning models — ads, e-commerce, marketplace — that earn from endpoints tagged with their business action (docs/02 business models table). Unit-test `earn()` with hand-computed numbers only; the simulator is wired in T4, so do not touch it here.

## Read first (only these; use the line ranges)
- `docs/02-core-loop.md:62-75`: model table (Ads ← views, E-commerce ← completed orders × order value, Marketplace ← % fee per transaction) and the rule "only tagged endpoints earn; browsing earns nothing".
- `docs/03-simulation-model.md:36-46`: endpoint JSON example showing `"action": "ad_view"` on an endpoint.
- `docs/03-simulation-model.md:321-334`: §8 `revenue = business_model.earn(t, successful_actions_by_endpoint, ...)` and "parameters come from the level's client definition".
- `sim/economy.gd` (merged by T1): file/class style to copy.
- `tests/sim/test_cdn_billing.gd:1-28`: GUT test style.

## Do
- Create `sim/business_models.gd` (all static-typed, RefCounted):
  - `class_name BusinessModel extends RefCounted` with:
    - `var _client: Dictionary = {}`, `var _endpoints: Array = []`.
    - `func configure(client: Dictionary, level: Dictionary) -> void`: store `_client = client`, `_endpoints = level.get("endpoints", [])`. Base earns nothing: `func earn(_tick: int, _actions_by_endpoint: Dictionary) -> float: return 0.0`. `_actions_by_endpoint` maps endpoint name → successful requests this tick.
    - `static func create(model: String, client: Dictionary, level: Dictionary) -> BusinessModel`: `"ads"` / `"e_commerce"` / `"marketplace"` → matching subclass, else (including `""` and `"subscription"` until T3) a plain `BusinessModel`; call `configure(client, level)` on it, then return.
  - Inner class `TaggedModel extends BusinessModel`: `var _tag: String = ""`, `var _rate_per_action: float = 0.0`. Overrides `configure()`: call `super`, then `_setup()`; `earn()` sums `float(actions.get(str(ep.get("name", "")), 0.0)) * _rate_per_action` over `_endpoints` whose `ep.get("action", "") == _tag`. Endpoints without the model's tag (or untagged) earn nothing.
  - Subclasses of `TaggedModel` overriding `_setup()` (read from `_client`): `AdsModel` → tag `"ad_view"`, rate `revenue_per_view`; `EcommerceModel` → tag `"order"`, rate `order_value`; `MarketplaceModel` → tag `"transaction"`, rate `transaction_value * fee_pct` (float math). Missing client params default to `0.0`.

## Verify
- New `tests/sim/test_business_models.gd`, calling `BusinessModel.create(...).earn(tick, actions)` directly with hand-computed numbers:
  1. Ads: endpoints `[{name "GET /feed", share 1.0, action "ad_view"}, {name "POST /photo", share 1.0}]`, client `{revenue_per_view: 0.004}`, `earn(0, {"GET /feed": 500.0, "POST /photo": 100.0}) == 2.0` — only the tagged endpoint pays.
  2. E-commerce: endpoint `[{name "POST /order", share 1.0, action "order"}]`, client `{order_value: 25.0}`, `earn(0, {"POST /order": 3.0}) == 75.0`.
  3. Marketplace: endpoint `[{name "POST /swap", share 1.0, action "transaction"}]`, client `{transaction_value: 40.0, fee_pct: 0.02}`, `earn(0, {"POST /swap": 10.0}) == 8.0`.
  4. Unknown/empty model string → `earn(...)` returns `0.0`; missing client params (e.g. no `order_value`) → `0.0`, no crash.
- `factory test tests/sim/test_business_models.gd` must pass, then the full gate (whole suite stays green; nothing else changes).

## Constraints
- Expected size: ~80 changed lines across 2 files (+ `sim/business_models.gd.uid`; commit it). Stop and report if much bigger.
- `sim/` purity, static types, no global rand. Model name strings exactly `"ads"`, `"e_commerce"`, `"marketplace"`; action tags exactly `"ad_view"`, `"order"`, `"transaction"`.
- Don't touch: `sim/simulator.gd` (T4 wires it), `sim/economy.gd`, `sim/level.gd`, `sim/level_validator.gd`, `data/`, `game/`, docs.

## Out of scope
- Subscription / interval payouts (T3), simulator wiring and per-endpoint success counting (T4).
- Latency→conversion penalty (docs/02 §"Latency hurts conversion") — later item; `earn()` takes no p95 yet.
- API platform model ("Later chapters" per docs/02 table).
