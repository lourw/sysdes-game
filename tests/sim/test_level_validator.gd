extends GutTest

## LevelValidator: one readable error per problem, each naming file + field.
## Valid baseline is the shipped data/levels/sourdough_slice.json.


const PATH: String = "res://data/levels/level.json"


func _valid() -> Dictionary:
	var f := FileAccess.open("res://data/levels/sourdough_slice.json", FileAccess.READ)
	return JSON.parse_string(f.get_as_text())


func test_valid_file_has_no_errors() -> void:
	var errors: Array[String] = LevelValidator.validate(_valid(), PATH)
	assert_true(errors.is_empty(), str(errors))


func test_missing_field_names_file_and_field() -> void:
	var data: Dictionary = _valid()
	data.erase("curve")
	var errors: Array[String] = LevelValidator.validate(data, PATH)
	assert_eq(errors.size(), 1)
	assert_string_contains(errors[0], "level.json")
	assert_string_contains(errors[0], "curve")


func test_unknown_component() -> void:
	var data: Dictionary = _valid()
	data["palette"] = ["client", "quantum"]
	var errors: Array[String] = LevelValidator.validate(data, PATH)
	assert_eq(errors.size(), 1)
	assert_string_contains(errors[0], "palette")
	assert_string_contains(errors[0], "quantum")


func test_every_registered_component_is_valid() -> void:
	var data: Dictionary = _valid()
	data["palette"] = [
		"client", "lb", "app", "db", "replica",
		"cache", "cdn", "queue", "worker",
	]
	var errors: Array[String] = LevelValidator.validate(data, PATH)
	assert_true(errors.is_empty(), str(errors))


func test_bad_endpoint() -> void:
	var data: Dictionary = _valid()
	data["endpoints"] = [{"share": 0.5}]
	var errors: Array[String] = LevelValidator.validate(data, PATH)
	assert_eq(errors.size(), 1)
	assert_string_contains(errors[0], "endpoints")

	data = _valid()
	data["endpoints"] = [{"name": "x", "share": 4.0}]
	errors = LevelValidator.validate(data, PATH)
	assert_eq(errors.size(), 1)
	assert_string_contains(errors[0], "share")


func test_bad_forecast() -> void:
	var data: Dictionary = _valid()
	data["forecast"] = "crystal"
	var errors: Array[String] = LevelValidator.validate(data, PATH)
	assert_eq(errors.size(), 1)
	assert_string_contains(errors[0], "forecast")


func test_length_must_be_positive() -> void:
	var data: Dictionary = _valid()
	data["length"] = 0
	var errors: Array[String] = LevelValidator.validate(data, PATH)
	assert_eq(errors.size(), 1)
	assert_string_contains(errors[0], "length")


# A misspelled field must not slip through silently; "_" keys are notes.
func test_unknown_field() -> void:
	var data: Dictionary = _valid()
	data["tiks_per_month"] = 30.0
	var errors: Array[String] = LevelValidator.validate(data, PATH)
	assert_eq(errors.size(), 1)
	assert_string_contains(errors[0], "tiks_per_month")
	assert_string_contains(errors[0], "unknown field")

	data = _valid()
	data["_note"] = "design sketch"
	errors = LevelValidator.validate(data, PATH)
	assert_true(errors.is_empty(), str(errors))


# Each case: [field name, broken entry]. One good entry precedes it, so every
# case must yield exactly one error naming events[1] and the field.
func test_bad_event() -> void:
	var good: Dictionary = {"kind": "crash", "node": "api", "at": 10, "duration": 5}
	var cases: Array = [
		["Dictionary", 7],
		["kind", {"kind": "explode", "node": "api", "at": 10, "duration": 5}],
		["kind", {"node": "api", "at": 10, "duration": 5}],
		["node", {"kind": "crash", "at": 10, "duration": 5}],
		["node", {"kind": "crash", "node": "", "at": 10, "duration": 5}],
		["at", {"kind": "crash", "node": "api", "duration": 5}],
		["at", {"kind": "crash", "node": "api", "at": -1, "duration": 5}],
		["duration", {"kind": "crash", "node": "api", "at": 10}],
		["duration", {"kind": "crash", "node": "api", "at": 10, "duration": 0}],
		["factor", {"kind": "degrade", "node": "api", "at": 10, "duration": 5}],
		["factor", {"kind": "degrade", "node": "api", "at": 10, "duration": 5, "factor": -0.5}],
		["factor", {"kind": "degrade", "node": "api", "at": 10, "duration": 5, "factor": 1.0}],
	]
	for c in cases:
		var data: Dictionary = _valid()
		data["events"] = [good, c[1]]
		var errors: Array[String] = LevelValidator.validate(data, PATH)
		assert_eq(errors.size(), 1, "%s -> %s" % [str(c[1]), str(errors)])
		assert_string_contains(errors[0], "events[1]")
		assert_string_contains(errors[0], str(c[0]))


# A degrade at the edge factor 0.0 is valid; crash needs no factor.
func test_good_events_validate_clean() -> void:
	var data: Dictionary = _valid()
	data["events"] = [
		{"kind": "crash", "node": "api", "at": 10, "duration": 5},
		{"kind": "degrade", "node": "api", "at": 0, "duration": 1, "factor": 0.0},
	]
	var errors: Array[String] = LevelValidator.validate(data, PATH)
	assert_true(errors.is_empty(), str(errors))


# Each case: [field name, broken patch]. One good entry precedes it.
func test_bad_patch() -> void:
	var good: Dictionary = {"name": "hotfix", "deadline": 30, "penalty": 100.0}
	var cases: Array = [
		["Dictionary", 7],
		["name", {"deadline": 30, "penalty": 100.0}],
		["name", {"name": "", "deadline": 30, "penalty": 100.0}],
		["deadline", {"name": "hotfix", "penalty": 100.0}],
		["deadline", {"name": "hotfix", "deadline": -1, "penalty": 100.0}],
		["penalty", {"name": "hotfix", "deadline": 30, "penalty": -1.0}],
	]
	for c in cases:
		var data: Dictionary = _valid()
		data["patches"] = [good, c[1]]
		var errors: Array[String] = LevelValidator.validate(data, PATH)
		assert_eq(errors.size(), 1, "%s -> %s" % [str(c[1]), str(errors)])
		assert_string_contains(errors[0], "patches[1]")
		assert_string_contains(errors[0], str(c[0]))


# Each case: [field name, broken work value]. One good endpoint with one good
# work item precedes it, so every case yields one error naming the entry.
func test_bad_endpoint_work() -> void:
	var good_ep: Dictionary = {
		"name": "GET /feed", "share": 1.0, "work": [{"op": "read", "count": 1}],
	}
	var cases: Array = [
		["work", "read"],
		["Dictionary", [{"op": "read"}, 7]],
		["op", [{"op": "read"}, {"op": "call", "count": 1}]],
		["op", [{"op": "read"}, {"count": 1}]],
		["count", [{"op": "read"}, {"op": "write", "count": 0}]],
		["count", [{"op": "read"}, {"op": "write", "count": "x"}]],
	]
	for c in cases:
		var data: Dictionary = _valid()
		var eps: Array = [good_ep.duplicate(true), {"name": "POST /x", "share": 0.0}]
		eps[1]["work"] = c[1]
		data["endpoints"] = eps
		var errors: Array[String] = LevelValidator.validate(data, PATH)
		assert_eq(errors.size(), 1, "%s -> %s" % [str(c[1]), str(errors)])
		assert_string_contains(errors[0], "endpoints[1].work")
		assert_string_contains(errors[0], str(c[0]))
