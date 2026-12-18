Schedule crash and degrade events from level data (docs/03 §7): a new
Events class answers "capacity scale of node X at tick T" as pure
functions of (id, tick), so replays stay deterministic and nothing is
restored at window end. NodeModel scales capacity by that factor; the LB
adds health checks that keep sending to a dead downstream for the 5 s
detection delay, then route around it; a cache crash resets warmth and
revives cold so the thundering herd lands on the DB.

Covered by tests/sim/test_events.gd, test_lb_health.gd and
test_cache_events.gd with hand-computed numbers.
