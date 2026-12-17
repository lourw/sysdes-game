extends GutTest


func test_claude_md_covers_rules() -> void:
	var text := FileAccess.get_file_as_string("res://CLAUDE.md")
	for needle: String in ["docs/", "make test", "make lint", "**`sim/` is pure.**", "player_input.gd"]:
		assert_string_contains(text, needle)


func test_sql_single_primary_documented() -> void:
	var sim := FileAccess.get_file_as_string("res://docs/03-simulation-model.md")
	assert_string_contains(sim, "Only one DB Primary can be wired")
	assert_string_contains(sim, "never applies to primaries")
	assert_string_contains(sim, "**SQL** database")
	assert_string_contains(sim, "all writes")
	var scope := FileAccess.get_file_as_string("res://docs/05-mvp-scope.md")
	assert_string_contains(scope, "NoSQL")


func test_replica_wiring_is_documented() -> void:
	var sim := FileAccess.get_file_as_string("res://docs/03-simulation-model.md")
	var row := ""
	for line: String in sim.split("\n"):
		if line.begins_with("| **Read Replica**"):
			row = line
	assert_gt(row.length(), 0)
	assert_string_contains(row, "wired")
	assert_string_contains(sim, "dashed line")
