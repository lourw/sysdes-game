extends GutTest
## SimClock: 5 sim ticks per real second at 1x and 20 at 4x, whatever the
## frame rate (docs/03-simulation-model.md §1: playback is not frame time).


func _total(speed: float, frame: float, frames: int) -> int:
	var clock := SimClock.new()
	clock.speed = speed
	var total := 0
	for i in frames:
		total += clock.advance(frame)
	return total


func test_rate_is_frame_rate_independent() -> void:
	assert_eq(_total(1.0, 1.0 / 60.0, 60), 5, "60 frames of 1/60 s give 5 ticks at 1x")
	assert_eq(_total(1.0, 0.1, 10), 5, "10 frames of 0.1 s give 5 ticks at 1x")


func test_4x_gives_20_ticks() -> void:
	assert_eq(_total(4.0, 1.0 / 60.0, 60), 20, "one second at 4x gives 20 ticks")


func test_cap_is_20_ticks_per_call() -> void:
	var clock := SimClock.new()
	clock.speed = 4.0
	assert_eq(clock.advance(100.0), 20, "one call never returns more than 20")
