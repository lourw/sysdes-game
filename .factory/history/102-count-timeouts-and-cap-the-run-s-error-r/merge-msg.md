The run's error_rate ignored client-side timeout_errors, so timing-out
requests showed as successes, and unit-amplified DB drops (1200 units
on a 400 req/s run) pushed rates past 1.0.

Sum timeout errors into the run rate and cap run, node and client
rates at 1.0; amplification cannot make more than every request fail.
