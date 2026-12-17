class_name SimClock
extends RefCounted
## Turns real time into sim ticks at a fixed rate (docs/03-simulation-model.md
## §1): TICKS_PER_SECOND per real second at 1x. Frame time goes in, whole
## ticks come out, the remainder is kept, so playback is frame-rate
## independent.

const TICKS_PER_SECOND := 5.0
const MAX_TICKS_PER_CALL := 20  # catch-up cap, so a stall can't spiral

var speed: float = 1.0  # 1.0 or 4.0 from the run view's buttons

var _acc: float = 0.0  # ticks owed but not handed out yet


func advance(delta: float) -> int:
	_acc += delta * speed * TICKS_PER_SECOND
	# +1e-6: 60 x 1/60 s sums to just under 1.0 s in floats; don't lose a tick.
	var ticks: int = mini(int(_acc + 1e-6), MAX_TICKS_PER_CALL)
	_acc -= float(ticks)
	return ticks
