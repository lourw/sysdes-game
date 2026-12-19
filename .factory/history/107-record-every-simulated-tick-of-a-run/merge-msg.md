Emit snapshot_ready inside the step loop instead of once after it, so a slow
frame (many ticks in one _process call) no longer drops every tick but the
last. Recordings made at high speed or under frame hitches now contain every
simulated tick, in order.

Canvas, dots and HUD still refresh at most once per frame from the latest
snapshot, so rendering cost is unchanged. New test drives two 1s frames at
1x and asserts ticks 0-11 each arrive exactly once.
