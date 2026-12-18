class_name Router
extends RefCounted

## Per-class priority tiers in documented priority order (docs/03 §3).
## Tiers for cache/cdn/shard router are added as those components land;
## "job" routes to the queue first, then to any worker directly.
const PRIORITY := {
	"api": ["lb", "app"],
	"read": ["replica", "db"],
	"write": ["db"],
	"job": ["queue", "worker"],
	"static": ["cdn", "app"],
}

## Every request class, in documented order (docs/03 §3). Typed so the
## forwarding components can return it from an Array[String] method.
const CLASSES: Array[String] = ["api", "read", "write", "job", "static"]

## Which classes each component type accepts (docs/03 §"Accepts" column).
const ACCEPTS := {
	"client": [],
	"lb": ["api", "read", "write", "job", "static"],
	"app": ["api", "read", "write", "job", "static"],
	"db": ["read", "write"],
	"replica": ["read"],
	"cache": ["read"],
	"cdn": ["static"],
	"queue": ["job"],
	"worker": ["job"],
}


## True if a node of `type_name` takes requests of class `cls`.
## Unknown types accept nothing.
static func accepts(type_name: String, cls: String) -> bool:
	var accepted: Array = ACCEPTS.get(type_name, [])
	return accepted.has(cls)


## Ids of the downstream nodes that receive class `cls`: every accepting
## id is ranked by its type's index in PRIORITY[cls] (types outside the
## chain rank after all chain types); the lowest-rank ids come back in
## input order. Empty if nothing accepts.
static func targets(cls: String, downs: Dictionary) -> Array[String]:
	var chain: Array = PRIORITY.get(cls, [])
	var best: int = chain.size()
	var out: Array[String] = []
	for id: String in downs:
		var type_name: String = downs[id]
		if not accepts(type_name, cls):
			continue
		var rank: int = chain.find(type_name)
		if rank == -1:
			rank = chain.size()
		if rank < best:
			best = rank
			out.clear()
			out.append(id)
		elif rank == best:
			out.append(id)
	return out


## Rule 6 (docs/03): even shares over the healthy ids. An id is healthy
## unless `healthy` maps it to false; unhealthy ids are absent from the
## result. A rank group can mix two accepts-all fallback types (e.g.
## "read" with only lb + app downstream); splitting evenly across it is
## fine. Empty if `ids` is empty or nothing is healthy.
static func split(ids: Array[String], healthy: Dictionary) -> Dictionary:
	var alive: Array[String] = []
	for id: String in ids:
		if healthy.get(id, true):
			alive.append(id)
	var out: Dictionary = {}
	if alive.is_empty():
		return out
	var share: float = 1.0 / float(alive.size())
	for id: String in alive:
		out[id] = share
	return out


## Target id -> share summing to 1.0 for class `cls`, or empty when the
## class is unroutable. Priority picks the tier, split divides it.
static func route(cls: String, downs: Dictionary, healthy: Dictionary) -> Dictionary:
	return split(targets(cls, downs), healthy)


## The classes with no accepting downstream node (docs/03 §3: "your writes
## have nowhere to go"), in input order.
static func unroutable(classes: Array[String], downs: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for cls: String in classes:
		if targets(cls, downs).is_empty():
			out.append(cls)
	return out
