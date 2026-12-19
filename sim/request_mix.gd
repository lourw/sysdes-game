class_name RequestMix
extends RefCounted

## Average work one request does, per request class (docs/03 §2).
## With endpoints this is the endpoint fan-out averaged over traffic;
## without, it falls back to the legacy `read_share` split so levels
## without endpoints keep today's numbers.


## Returns float counts for "read", "write" and "job", describing API
## requests: static-only endpoints are left out (item 106) and the
## remaining shares are averaged (shares are not normalized). With no
## endpoints, a zero share sum, or no endpoint listing any work:
## read = read_share (default 1.0), write = 1 - read_share, job = 0.
## With only static endpoints: all counts 0.
static func per_request(level: Dictionary) -> Dictionary:
	var read_share: float = float(level.get("read_share", 1.0))
	var endpoints: Array = level.get("endpoints", [])
	var api: Array = _api_endpoints(endpoints)
	if not endpoints.is_empty() and api.is_empty():
		return {"read": 0.0, "write": 0.0, "job": 0.0}
	var share_sum: float = 0.0
	for endpoint: Dictionary in api:
		share_sum += float(endpoint.get("share", 0.0))
	var classes: Dictionary = Endpoints.expand_all(api, 1.0)
	if share_sum <= 0.0 or classes.is_empty():
		return {"read": read_share, "write": 1.0 - read_share, "job": 0.0}
	return {
		"read": float(classes.get("read", 0.0)) / share_sum,
		"write": float(classes.get("write", 0.0)) / share_sum,
		"job": float(classes.get("job", 0.0)) / share_sum,
	}


## Share of API requests whose endpoint uses any class in `classes`
## (docs/03 §3 line 119: work with no accepting downstream is an error).
## Static-only endpoints are left out (item 106); endpoints' shares are
## divided by the remaining share sum (shares are not normalized),
## capped at 1; with only static endpoints the result is 0. Without
## usable endpoints the legacy split stands: "read" contributes
## read_share, "write" contributes 1 - read_share, "job" nothing (the
## legacy mix has no static class and no jobs).
static func needing(level: Dictionary, classes: Array[String]) -> float:
	var endpoints: Array = level.get("endpoints", [])
	var api: Array = _api_endpoints(endpoints)
	if not endpoints.is_empty() and api.is_empty():
		return 0.0
	var share_sum: float = 0.0
	var needed: float = 0.0
	for endpoint: Dictionary in api:
		var share: float = float(endpoint.get("share", 0.0))
		share_sum += share
		var classes_used: Dictionary = Endpoints.expand(
			endpoint.get("work", []), 1.0)
		for cls: String in classes_used:
			if classes.has(cls):
				needed += share
				break
	if endpoints.is_empty() or share_sum <= 0.0:
		var read_share: float = float(level.get("read_share", 1.0))
		var legacy: float = 0.0
		if classes.has("read"):
			legacy += read_share
		if classes.has("write"):
			legacy += 1.0 - read_share
		return minf(legacy, 1.0)
	return minf(needed / share_sum, 1.0)


## Share of requests that are purely static: endpoints with non-empty
## work where every work item is op "static", divided by the sum of
## shares (shares are not normalized). 0.0 without endpoints or with a
## zero share sum — the legacy mix has no static class.
static func static_share(level: Dictionary) -> float:
	var endpoints: Array = level.get("endpoints", [])
	if endpoints.is_empty():
		return 0.0
	var share_sum: float = 0.0
	var statics: float = 0.0
	for endpoint: Dictionary in endpoints:
		var share: float = float(endpoint.get("share", 0.0))
		share_sum += share
		if _is_static_only(endpoint):
			statics += share
	if share_sum <= 0.0:
		return 0.0
	return minf(statics / share_sum, 1.0)


## Endpoints that are not static-only: the ones whose work describes API
## requests (item 106).
static func _api_endpoints(endpoints: Array) -> Array:
	var out: Array = []
	for endpoint: Dictionary in endpoints:
		if not _is_static_only(endpoint):
			out.append(endpoint)
	return out


## True when the endpoint's work is non-empty and every item is op
## "static".
static func _is_static_only(endpoint: Dictionary) -> bool:
	var work: Array = endpoint.get("work", [])
	if work.is_empty():
		return false
	for item: Dictionary in work:
		if str(item.get("op", "")) != "static":
			return false
	return true
