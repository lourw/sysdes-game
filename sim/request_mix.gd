class_name RequestMix
extends RefCounted

## Average work one request does, per request class (docs/03 §2).
## With endpoints this is the endpoint fan-out averaged over traffic;
## without, it falls back to the legacy `read_share` split so levels
## without endpoints keep today's numbers.


## Returns float counts for "read", "write" and "job".
## With endpoints: Endpoints.expand_all(endpoints, 1.0) / sum of shares
## (shares are not normalized). With no endpoints, a zero share sum, or
## no endpoint listing any work: read = read_share (default 1.0),
## write = 1 - read_share, job = 0.
static func per_request(level: Dictionary) -> Dictionary:
	var read_share: float = float(level.get("read_share", 1.0))
	var endpoints: Array = level.get("endpoints", [])
	var share_sum: float = 0.0
	for endpoint: Dictionary in endpoints:
		share_sum += float(endpoint.get("share", 0.0))
	var classes: Dictionary = Endpoints.expand_all(endpoints, 1.0)
	if endpoints.is_empty() or share_sum <= 0.0 or classes.is_empty():
		return {"read": read_share, "write": 1.0 - read_share, "job": 0.0}
	return {
		"read": float(classes.get("read", 0.0)) / share_sum,
		"write": float(classes.get("write", 0.0)) / share_sum,
		"job": float(classes.get("job", 0.0)) / share_sum,
	}


## Share of requests whose endpoint uses any class in `classes`
## (docs/03 §3 line 119: work with no accepting downstream is an error).
## Endpoints' shares divided by the share sum (shares are not
## normalized), capped at 1. Without usable endpoints the legacy split
## stands: "read" contributes read_share, "write" contributes
## 1 - read_share, "job" nothing (the legacy mix has no jobs).
static func needing(level: Dictionary, classes: Array[String]) -> float:
	var endpoints: Array = level.get("endpoints", [])
	var share_sum: float = 0.0
	var needed: float = 0.0
	for endpoint: Dictionary in endpoints:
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
