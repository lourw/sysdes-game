extends GutTest
## AC3: node color follows utilization (Health.state + ComponentNode.show_metrics)
## and the HUD shows cash, p99 (ms), error rate and tick / length.


func test_health_thresholds() -> void:
	assert_eq(Health.state(0.0, true), "ok", "idle is ok")
	assert_eq(Health.state(0.69, true), "ok", "just below 0.7 is ok")
	assert_eq(Health.state(0.7, true), "warn", "0.7 is warn")
	assert_eq(Health.state(0.94, true), "warn", "just below 0.95 is warn")
	assert_eq(Health.state(0.95, true), "bad", "0.95 is bad")
	assert_eq(Health.state(1.4, true), "bad", "over capacity is bad")
	assert_eq(Health.state(0.1, false), "bad", "unhealthy is bad at any rho")


func test_hud_shows_cash_and_p99() -> void:
	var scene := load("res://game/run/hud.tscn") as PackedScene
	var hud := scene.instantiate() as RunHud
	assert_not_null(hud, "hud.tscn instantiates a RunHud")
	add_child_autofree(hud)
	var snap := Snapshot.new()
	snap.tick = 4
	snap.cash = 1234.0
	snap.p99 = 0.25  # seconds; HUD shows ms
	snap.error_rate = 0.02
	hud.show_snapshot(snap, 10)
	assert_string_contains(hud.text, "1234", "cash on screen")
	assert_string_contains(hud.text, "250", "p99 shown in ms")
	assert_string_contains(hud.text, "2.0", "error rate in percent")
	assert_string_contains(hud.text, "5/10", "tick / length")


func test_show_metrics_tints_by_state() -> void:
	var node := ComponentNode.new()
	add_child_autofree(node)
	node.setup("app_1", "app")
	node.show_metrics({"rho": 0.97, "backlog": 12.0, "healthy": true})
	assert_eq(node.self_modulate, Health.COLORS["bad"], "hot node tinted bad")
	assert_eq(node._metrics_label.text, "Full 97% · 12 waiting",
		"word paired with color, percent, waiting backlog")
	node.show_metrics({"rho": 0.3, "backlog": 0.0, "healthy": true})
	assert_eq(node.self_modulate, Health.COLORS["ok"], "cool node tinted ok")
	assert_eq(node._metrics_label.text, "OK 30%",
		"no queue mention when nothing is waiting")


func test_app_count_shows_live_servers() -> void:
	# AC5: the count on an app node follows the servers live in the pool.
	var node := ComponentNode.new()
	add_child_autofree(node)
	node.setup("app_1", "app")
	node.show_metrics({"servers": 3, "healthy": true})
	assert_eq(node.get_node("CountRow/Count").text, "3",
		"count label shows the live server count")


func test_metrics_use_only_drawable_characters() -> void:
	# Regression (088): ✓ ⚠ ✕ are missing from the built-in font, so the
	# status symbols rendered as blanks in the web build.
	var node := ComponentNode.new()
	add_child_autofree(node)
	node.setup("app_1", "app")
	var font: Font = ThemeDB.fallback_font
	var rho_by_state := {"ok": 0.3, "warn": 0.8, "bad": 0.97}
	for st: String in rho_by_state:
		node.show_metrics({"rho": rho_by_state[st], "backlog": 12.0,
			"healthy": true, "booting": [60]})
		var text: String = node._metrics_label.text
		for i: int in text.length():
			var c: String = text[i]
			assert_true(font.has_char(c.unicode_at(0)),
				"%s state: '%s' exists in the built-in font" % [st, c])
