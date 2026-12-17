extends GutTest

## Every shipped level file (data/levels/*.json) must parse, validate through
## LevelValidator, and load into a typed Level. Proves the level pipeline on
## real data (docs/03-simulation-model.md §2).


func _json_paths() -> Array[String]:
	var paths: Array[String] = []
	var dir := DirAccess.open("res://data/levels")
	assert_not_null(dir, "data/levels/ directory exists")
	if dir == null:
		return paths
	for f: String in dir.get_files():
		if f.ends_with(".json"):
			paths.append("res://data/levels/" + f)
	return paths


func test_every_level_file_validates() -> void:
	var paths := _json_paths()
	assert_false(paths.is_empty(), "data/levels/ contains at least one .json file")
	for path in paths:
		var f := FileAccess.open(path, FileAccess.READ)
		assert_not_null(f, "%s opens for reading" % path)
		if f == null:
			continue
		var data: Variant = JSON.parse_string(f.get_as_text())
		assert_true(data is Dictionary, "%s parses as a Dictionary" % path)
		if not (data is Dictionary):
			continue
		var errors: Array[String] = LevelValidator.validate(data, path)
		assert_true(errors.is_empty(), "%s -> %s" % [path, errors])


func test_every_level_file_loads_typed() -> void:
	var paths := _json_paths()
	assert_false(paths.is_empty(), "data/levels/ contains at least one .json file")
	for path in paths:
		var lv := Level.load_file(path)
		assert_ne(lv.id, "", "%s: id loads" % path)
		assert_gt(lv.length, 0, "%s: length > 0" % path)
		assert_false(lv.curve.is_empty(), "%s: curve non-empty" % path)
