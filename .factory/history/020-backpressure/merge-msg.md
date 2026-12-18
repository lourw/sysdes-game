Apply a Little's Law capacity cap (max_concurrency x servers / last tick's
response time) so a slow DB raises a caller's latency and cuts its effective
capacity while its CPU stays idle, and Queue's decouples_callers() breaks
that chain so writes show lag instead of latency. Clients now count requests
slower than their timeout (default 2 s) as timeout_errors without changing
any rate, so timed-out requests still consume capacity.

A nonzero App max_concurrency default is left to an owner decision: it would
rewrite the saturation numbers pinned by tests/sim/test_simulator.gd (docs/03).
