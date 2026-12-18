Score finished runs with the level's targets and the docs/02 star ladder,
replacing the interim SliceResult: pass requires p99 held in every
10-tick window (Chaos levels allow grace_windows), run-averaged error
rate within target, and final cash >= 0. Passed runs earn ★★ at the
cash target and ★★★ only when never in debt plus surviving the bonus
event or breaching no window.

Adds grace_windows support and tests/sim/test_scorer.gd with hand-built
snapshots; SliceResult call sites updated.
