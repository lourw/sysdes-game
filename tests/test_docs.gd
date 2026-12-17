extends GutTest


func test_claude_md_covers_rules() -> void:
	var text := FileAccess.get_file_as_string("res://CLAUDE.md")
	for needle: String in ["docs/", "make test", "make lint", "**`sim/` is pure.**"]:
		assert_string_contains(text, needle)
