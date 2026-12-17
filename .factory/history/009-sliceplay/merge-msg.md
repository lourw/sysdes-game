Add the sourdough_slice level (600 ticks, 200->800 req/s, p99/error
targets) and SliceResult: one App S peaks over the p99 target, three
hold. Main launches runs from the player's design once a Client->DB
path exists and shows a pass/fail panel with Retry. During a run, app
nodes offer "+ server", queueing add_app with a boot countdown so the
slice is playable end to end: build -> run -> result.
