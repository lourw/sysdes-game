extends RefCounted
## Test helper: performs real mouse and keyboard input through a viewport,
## so tests exercise the same input pipeline a player does. Load with
## preload; intentionally has no class_name.


## Left click at a viewport position: motion, then press and release.
static func click(viewport: Viewport, at: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	motion.relative = Vector2.ZERO
	viewport.push_input(motion, true)

	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = at
	press.global_position = at
	viewport.push_input(press, true)

	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = at
	release.global_position = at
	viewport.push_input(release, true)


## Left click the center of a control's global rect, through its viewport.
static func click_control(control: Control) -> void:
	var viewport := control.get_viewport()
	assert(viewport != null, "the control must be inside a tree")
	var center := control.get_global_rect().get_center()
	# An embedded window (a dialog) is its own viewport but only receives
	# input through the viewport that embeds it, and a child's global rect
	# omits the window's position. Walk up to the embedder, adding offsets.
	while viewport is Window and viewport != viewport.get_tree().root:
		var window := viewport as Window
		center += Vector2(window.position)
		var host := window.get_parent()  # embedded windows stay in the tree
		if host == null:
			break
		viewport = host.get_viewport()
	click(viewport, center)


## Left-button drag: press at `from`, 10 motions, release at `to`.
static func drag(viewport: Viewport, from: Vector2, to: Vector2) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = from
	press.global_position = from
	viewport.push_input(press, true)

	var steps := 10
	var last := from
	for i in range(1, steps + 1):
		var motion := InputEventMouseMotion.new()
		motion.position = from.lerp(to, float(i) / float(steps))
		motion.global_position = motion.position
		motion.relative = motion.position - last
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT
		viewport.push_input(motion, true)
		last = motion.position

	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = to
	release.global_position = to
	viewport.push_input(release, true)


## Key press: down then up, with keycode and physical_keycode set.
static func press_key(viewport: Viewport, key: Key) -> void:
	var down := InputEventKey.new()
	down.keycode = key
	down.physical_keycode = key
	down.pressed = true
	viewport.push_input(down, true)

	var up := InputEventKey.new()
	up.keycode = key
	up.physical_keycode = key
	up.pressed = false
	viewport.push_input(up, true)
