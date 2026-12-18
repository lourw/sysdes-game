class_name CacheSim
extends ComponentSim
## Cache tier (docs/03 Cache row + §9 table): mu 50k all sizes, base 1 ms,
## cost 40/80/160, holds 2/4/8 key buckets. Hit rate = popularity mass of
## the cached buckets x warmth; starts cold, warms from misses. Hits are
## absorbed; read-through forwards misses downstream, and a crash resets
## warmth (thundering herd) and, for read-through, blocks reads (capacity 0).


var warmth: float = 0.0  # 0 cold .. 1 fully warm
var crashed: bool = false
var pattern: String
var _mass: float  # cached popularity mass, from held buckets
var _fill_rate: float  # warmth gained per missed req/s
var _crash_servers: int = 0  # servers to restore on revive (read-through)


func _init(node: Dictionary, level: Dictionary) -> void:
	super(node, level)
	base_latency = 0.001
	var size: String = str(node.get("size", "S"))
	monthly_cost = {"S": 40.0, "M": 80.0, "L": 160.0}.get(size, 40.0)
	var held: int = {"S": 2, "M": 4, "L": 8}.get(size, 2)
	var weights: PackedFloat32Array = KeyBuckets.weights(float(level.get("skew", 1.0)))
	_mass = 0.0
	for i in range(held):
		_mass += weights[i]
	pattern = str(node.get("config", {}).get("pattern", "cache-aside"))
	_fill_rate = float(level.get("cache_fill_rate", 0.001))


func _mu(_node: Dictionary) -> float:
	return 50000.0  # all sizes (docs/03 §9)


func boot_ticks() -> int:
	return 30  # docs/02:117


func health_ticks() -> int:
	return 0  # docs/03:296: no LB health check for caches


## A new cache server joins cold (docs/03 "New cache" row): it holds nothing
## cached, so the pool's warmth spreads x (n-1)/n and it adds no cached
## content at first. Warms via warm().
func on_server_joined() -> void:
	if model.servers > 1:
		warmth *= float(model.servers - 1) / float(model.servers)


func cached_mass() -> float:
	return _mass


func hit_rate() -> float:
	return _mass * warmth


func miss_fraction() -> float:
	return 1.0 - hit_rate()


## Warm from a tick's missed traffic; hit rate uses the warmth at tick
## start, so callers read hits before warming. No-op once crashed.
func warm(in_rate: float) -> void:
	if crashed:
		return
	warmth = minf(1.0, warmth + _fill_rate * in_rate * miss_fraction())


## Crash (docs/03 §7): capacity 0 + warmth reset. With read-through the
## dead cache also blocks reads (docs/03 Cache row): zero servers turns
## its inbound reads into drops (errors). Cache-aside keeps absorbing —
## the App bypasses it instead.
func crash() -> void:
	crashed = true
	warmth = 0.0
	if pattern == "read-through" and model.servers > 0:
		_crash_servers = model.servers
		model.servers = 0


## Crash window over (docs/03 §7): back in service, but cold —
## warmth stays 0, so callers see the thundering herd while it re-warms.
func revive() -> void:
	crashed = false
	if pattern == "read-through" and model.servers == 0:
		model.servers = _crash_servers


## Cache-aside absorbs all reads (a sink); read-through forwards its
## miss fraction on to its own downstream (docs/03 §3 line 112).
func is_sink() -> bool:
	return pattern != "read-through"


## A read-through cache forwards reads; with no downstream that class
## is unroutable (docs/03 §3).
func forward_classes() -> Array[String]:
	var out: Array[String] = []
	if not is_sink():
		out.append("read")
	return out


## Read-through: each downstream gets miss_fraction() / n; hits are
## absorbed because the shares sum below 1.0. Warmth is read at the
## tick start (the loop warms after routing).
func outbound_shares(downs: Array[String], _sims: Dictionary, _tick: int) -> Dictionary:
	if pattern != "read-through" or downs.is_empty():
		return {}
	var out: Dictionary = {}
	var share: float = miss_fraction() / downs.size()
	for d in downs:
		out[d] = share
	return out
