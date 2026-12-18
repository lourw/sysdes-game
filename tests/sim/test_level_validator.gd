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
