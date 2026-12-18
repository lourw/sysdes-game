Add deploy operations so a release can actually reach the fleet: RollingDeploy
dips the pool by exactly one batch per boot window and lands the release when
the last batch returns, BigBangDeploy switches the whole pool in one tick, and
neither adds any cost (docs/02:127-128).

Release carries a performance effect (e.g. 30% less CPU per request) applied as
mu *= 1/(1 - reduction) (docs/03:185); simulator gains move_servers and
apply_release helpers for operations to use.

Tests pin the one-batch dip tick-by-tick, the batch-1 roll finishing at tick
131 with cash unchanged, and the one-tick big-bang flip with no dip.
