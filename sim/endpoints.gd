class_name Endpoints
extends RefCounted

## Endpoint fan-out: expands each endpoint's `work` into per-request-class
## rates (req/s), docs/03-simulation-model.md §"Endpoints (what levels
## define)". The App Server is where fan-out happens: 1,000 req/s of an
## endpoint with 3 reads gives 3,000 reads/s downstream.


## Map each work item's op to a request class and accumulate rate * count.
## Unknown ops (e.g. later "call") are skipped. Only non-zero classes appear.
static func expand(work: Array, rate: float) -> Dictionary:
	var out: Dictionary = {}
	for item: Dictionary in work:
		var cls := _class_for_op(str(item.get("op", "")))
		if cls == "":
			continue
		var n: float = float(item.get("count", 1))
		out[cls] = float(out.get(cls, 0.0)) + rate * n
	return out


## Sum expand() over all endpoints, each getting total * share.
## Shares are not normalized.
static func expand_all(endpoints: Array, total: float) -> Dictionary:
	var out: Dictionary = {}
	for endpoint: Dictionary in endpoints:
		var rate: float = total * float(endpoint.get("share", 0.0))
		var classes: Dictionary = expand(endpoint.get("work", []), rate)
		for cls: String in classes:
			out[cls] = float(out.get(cls, 0.0)) + float(classes[cls])
	return out


static func _class_for_op(op: String) -> String:
	match op:
		"read":
			return "read"
		"write":
			return "write"
		"enqueue":
			return "job"
		"static":
			return "static"
	return ""
