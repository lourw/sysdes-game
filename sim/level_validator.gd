class_name LevelValidator
extends RefCounted

## Shape checks for a parsed level Dictionary, before the sim loads it.
##
## Pure function: the caller passes the file path only so each error can name
## the file. Every error is "<path>: <field>: <problem>"; all problems are
## collected, never just the first. Field set mirrors sim/level.gd
## (docs/03-simulation-model.md §2); component types are those in
## sim/components/registry.gd, forecast modes docs/03 §2.


const FORECASTS: Array[String] = ["full", "fuzzy", "words", "none"]
const EVENT_KINDS: Array[String] = ["crash", "degrade"]
const WORK_OPS: Array[String] = ["read", "write", "enqueue", "static"]

# Every top-level key the sim reads (sim/level.gd plus keys read directly with
# level.get() elsewhere in sim/). A ticket adding a level field must add it
# here too, or the validator rejects it as unknown.
const FIELDS: Array[String] = [
	"id", "name", "length", "curve", "targets",
	"noise", "read_share", "starting_cash", "revenue_per_request",
	"ticks_per_month", "client", "business_model", "endpoints", "events",
	"releases", "palette", "forecast",
	"patches", "skew", "timeout", "cache_fill_rate", "region", "bonus_event",
]


static func validate(data: Dictionary, path: String) -> Array[String]:
	var errs: Array[String] = []

	# Required fields.
	_check_text(data, path, "id", errs)
	_check_text(data, path, "name", errs)
	_check_length(data, path, errs)
	_check_curve(data, path, errs)
	_check_targets(data, path, errs)

	# Optional fields: validated only when present.
	_check_number(data, path, "noise", 0.0, INF, errs)
	_check_number(data, path, "read_share", 0.0, 1.0, errs)
	_check_number(data, path, "starting_cash", 0.0, INF, errs)
	_check_number(data, path, "revenue_per_request", 0.0, INF, errs)
	_check_number(data, path, "ticks_per_month", 0.0, INF, errs, true)
	_check_dict(data, path, "client", errs)
	_check_string(data, path, "business_model", errs)
	if data.has("forecast"):
		var fcast: Variant = data["forecast"]
		if not (fcast is String) or not (fcast in FORECASTS):
			errs.append(_err(path, "forecast",
				"expected one of %s, got %s" % [", ".join(FORECASTS), _kind(fcast)]))
	if data.has("palette"):
		_check_array(data, path, "palette", errs)
		if data["palette"] is Array:
			var raw: Array = data["palette"]
			for i in range(raw.size()):
				var entry: Variant = raw[i]
				if not (entry is String) or not ComponentRegistry.TYPES.has(entry):
					errs.append(_err(path, "palette",
						"unknown component %s" % str(entry)))
	if data.has("endpoints"):
		_check_array(data, path, "endpoints", errs)
		if data["endpoints"] is Array:
			_check_endpoints(data["endpoints"], path, errs)
	_check_array(data, path, "events", errs)
	if data.get("events") is Array:
		_check_events(data["events"], path, errs)
	_check_array(data, path, "releases", errs)
	_check_array(data, path, "patches", errs)
	if data.get("patches") is Array:
		_check_patches(data["patches"], path, errs)
	# Unknown top-level keys (misspelled fields) must not slip through.
	# Keys starting with "_" are allowed as notes.
	for key: String in data.keys():
		if not key.begins_with("_") and not (key in FIELDS):
			errs.append(_err(path, key, "unknown field"))
	return errs


static func _check_length(data: Dictionary, path: String, errs: Array[String]) -> void:
	if not data.has("length"):
		errs.append(_err(path, "length", "missing"))
		return
	var v: Variant = data["length"]
	if not _is_num(v):
		errs.append(_err(path, "length", "expected int, got %s" % _kind(v)))
	elif floorf(float(v)) != float(v):
		errs.append(_err(path, "length", "expected int, got %s" % _kind(v)))
	elif int(v) < 1:
		errs.append(_err(path, "length", "expected >= 1, got %d" % int(v)))


static func _check_curve(data: Dictionary, path: String, errs: Array[String]) -> void:
	if not data.has("curve"):
		errs.append(_err(path, "curve", "missing"))
		return
	if not (data["curve"] is Array):
		errs.append(_err(path, "curve", "expected Array, got %s" % _kind(data["curve"])))
		return
	var curve: Array = data["curve"]
	if curve.is_empty():
		errs.append(_err(path, "curve", "expected a non-empty Array"))
		return
	for i in range(curve.size()):
		var kf: Variant = curve[i]
		if not (kf is Array) or (kf as Array).size() != 2 \
				or not _is_num((kf as Array)[0]) or not _is_num((kf as Array)[1]):
			errs.append(_err(path, "curve[%d]" % i,
				"expected a 2-element Array of numbers"))


static func _check_targets(data: Dictionary, path: String, errs: Array[String]) -> void:
	if not data.has("targets"):
		errs.append(_err(path, "targets", "missing"))
		return
	if not (data["targets"] is Dictionary):
		errs.append(_err(path, "targets", "expected Dictionary, got %s"
			% _kind(data["targets"])))
		return
	_check_field(data["targets"], path, "targets.p99_ms", 0.0, INF, errs)
	_check_field(data["targets"], path, "targets.error_rate", 0.0, 1.0, errs)


static func _check_endpoints(eps: Array, path: String, errs: Array[String]) -> void:
	for i in range(eps.size()):
		var field := "endpoints[%d]" % i
		if not (eps[i] is Dictionary):
			errs.append(_err(path, field, "expected Dictionary, got %s" % _kind(eps[i])))
			continue
		var ep: Dictionary = eps[i]
		if not ep.has("name"):
			errs.append(_err(path, field, "missing name"))
		elif not (ep["name"] is String) or str(ep["name"]) == "":
			errs.append(_err(path, field, "name: expected a non-empty String"))
		if not ep.has("share"):
			errs.append(_err(path, field, "missing share"))
		elif not _is_num(ep["share"]) or float(ep["share"]) < 0.0 or float(ep["share"]) > 1.0:
			errs.append(_err(path, field, "share: expected a number in 0..1, got %s"
				% str(ep["share"])))
		if ep.has("work"):
			_check_work(ep["work"], path, field + ".work", errs)


# Anything Events._init would skip is an error in the file.
static func _check_events(events: Array, path: String, errs: Array[String]) -> void:
	for i in range(events.size()):
		var field := "events[%d]" % i
		if not (events[i] is Dictionary):
			errs.append(_err(path, field, "expected Dictionary, got %s" % _kind(events[i])))
			continue
		var ev: Dictionary = events[i]
		var kind: Variant = ev.get("kind", "")
		if not (kind in EVENT_KINDS):
			errs.append(_err(path, field, "kind: expected %s, got %s"
				% [" or ".join(EVENT_KINDS), _kind(kind)]))
		if not ev.has("node"):
			errs.append(_err(path, field, "missing node"))
		elif not (ev["node"] is String) or str(ev["node"]) == "":
			errs.append(_err(path, field, "node: expected a non-empty String"))
		if not ev.has("at"):
			errs.append(_err(path, field, "missing at"))
		elif not _is_num(ev["at"]) or float(ev["at"]) < 0.0:
			errs.append(_err(path, field, "at: expected a number >= 0, got %s"
				% str(ev["at"])))
		if not ev.has("duration"):
			errs.append(_err(path, field, "missing duration"))
		elif not _is_num(ev["duration"]) or float(ev["duration"]) <= 0.0:
			errs.append(_err(path, field, "duration: expected a number > 0, got %s"
				% str(ev["duration"])))
		if kind == "degrade":
			# The sim default (1.0) is skipped, so a degrade needs a real factor.
			if not ev.has("factor"):
				errs.append(_err(path, field, "missing factor"))
			elif not _is_num(ev["factor"]) or float(ev["factor"]) < 0.0 \
					or float(ev["factor"]) >= 1.0:
				errs.append(_err(path, field, "factor: expected a number in 0..<1, got %s"
					% str(ev["factor"])))


# Anything Simulator._init would skip is an error in the file. A missing
# penalty is not one: the sim defaults it to 0 and keeps the patch.
static func _check_patches(patches: Array, path: String, errs: Array[String]) -> void:
	for i in range(patches.size()):
		var field := "patches[%d]" % i
		if not (patches[i] is Dictionary):
			errs.append(_err(path, field, "expected Dictionary, got %s"
				% _kind(patches[i])))
			continue
		var p: Dictionary = patches[i]
		if not p.has("name"):
			errs.append(_err(path, field, "missing name"))
		elif not (p["name"] is String) or str(p["name"]) == "":
			errs.append(_err(path, field, "name: expected a non-empty String"))
		if not p.has("deadline"):
			errs.append(_err(path, field, "missing deadline"))
		elif not _is_num(p["deadline"]) or float(p["deadline"]) < 0.0:
			errs.append(_err(path, field, "deadline: expected a number >= 0, got %s"
				% str(p["deadline"])))
		if p.has("penalty"):
			if not _is_num(p["penalty"]) or float(p["penalty"]) < 0.0:
				errs.append(_err(path, field, "penalty: expected a number >= 0, got %s"
					% str(p["penalty"])))


# Unknown ops and non-positive counts are skipped by Endpoints.expand().
static func _check_work(work: Variant, path: String, field: String,
		errs: Array[String]) -> void:
	if not (work is Array):
		errs.append(_err(path, field, "expected Array, got %s" % _kind(work)))
		return
	var items: Array = work
	for i in range(items.size()):
		var wfield := "%s[%d]" % [field, i]
		if not (items[i] is Dictionary):
			errs.append(_err(path, wfield, "expected Dictionary, got %s"
				% _kind(items[i])))
			continue
		var item: Dictionary = items[i]
		var op: Variant = item.get("op", "")
		if Endpoints._class_for_op(str(op)) == "":
			errs.append(_err(path, wfield, "op: expected %s, got %s"
				% [" or ".join(WORK_OPS), _kind(op)]))
		if item.has("count"):
			if not _is_num(item["count"]) or float(item["count"]) <= 0.0:
				errs.append(_err(path, wfield, "count: expected a number > 0, got %s"
					% str(item["count"])))


static func _check_text(data: Dictionary, path: String, field: String,
		errs: Array[String]) -> void:
	if not data.has(field):
		errs.append(_err(path, field, "missing"))
	elif not (data[field] is String) or str(data[field]) == "":
		errs.append(_err(path, field, "expected a non-empty String, got %s"
			% _kind(data[field])))


static func _check_string(data: Dictionary, path: String, field: String,
		errs: Array[String]) -> void:
	if data.has(field) and not (data[field] is String):
		errs.append(_err(path, field, "expected String, got %s" % _kind(data[field])))


static func _check_dict(data: Dictionary, path: String, field: String,
		errs: Array[String]) -> void:
	if data.has(field) and not (data[field] is Dictionary):
		errs.append(_err(path, field, "expected Dictionary, got %s" % _kind(data[field])))


static func _check_array(data: Dictionary, path: String, field: String,
		errs: Array[String]) -> void:
	if data.has(field) and not (data[field] is Array):
		errs.append(_err(path, field, "expected Array, got %s" % _kind(data[field])))


static func _check_number(data: Dictionary, path: String, field: String,
		lo: float, hi: float, errs: Array[String], exclusive_lo: bool = false) -> void:
	if not data.has(field):
		return
	var v: Variant = data[field]
	if not _is_num(v):
		errs.append(_err(path, field, "expected a number, got %s" % _kind(v)))
	elif float(v) < lo or (exclusive_lo and float(v) == lo) or float(v) > hi:
		var bound := "0" if lo == 0.0 else str(lo)
		var op := "> %s" % bound if exclusive_lo else ">= %s" % bound
		errs.append(_err(path, field, "expected %s and <= %s, got %s"
			% [op, str(hi), str(v)]))


# Checks one key of a child Dictionary (field is the dotted path).
static func _check_field(dict: Dictionary, path: String, field: String,
		lo: float, hi: float, errs: Array[String]) -> void:
	var key: String = field.get_slice(".", 1)
	if not dict.has(key):
		errs.append(_err(path, field, "missing"))
	elif not _is_num(dict[key]):
		errs.append(_err(path, field, "expected a number, got %s" % _kind(dict[key])))
	elif float(dict[key]) < lo or float(dict[key]) > hi:
		errs.append(_err(path, field, "expected a number in %s..%s, got %s"
			% [str(lo), str(hi), str(dict[key])]))


static func _is_num(v: Variant) -> bool:
	return v is int or v is float


static func _kind(v: Variant) -> String:
	if v == null:
		return "null"
	if v is Array or v is Dictionary:
		return type_string(typeof(v))
	return type_string(typeof(v)) + " (%s)" % str(v)


static func _err(path: String, field: String, problem: String) -> String:
	return "%s: %s: %s" % [path, field, problem]
